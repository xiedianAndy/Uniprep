/**
 * Auth.js 主配置文件
 * 包含完整的认证逻辑和数据库操作
 */

import NextAuth from 'next-auth';
import authConfig from './auth.config';
import { supabaseAdmin } from '@/lib/supabase';
import bcrypt from 'bcryptjs';
import type { User, Account } from '@/types/database';

export const { handlers, auth, signIn, signOut } = NextAuth({
  ...authConfig,
  
  callbacks: {
    ...authConfig.callbacks,
    
    async signIn({ user, account, profile }) {
      try {
        // OAuth 登录处理
        if (account && account.provider !== 'credentials') {
          const providerAccountId = account.providerAccountId!;
          const providerType = account.provider as Account['provider_type'];
          
          // 1. 检查该 OAuth 账号是否已注册
          const { data: existingAccount } = await supabaseAdmin
            .from('accounts')
            .select('user_id, users(*)')
            .eq('provider_type', providerType)
            .eq('provider_account_id', providerAccountId)
            .single();
          
          if (existingAccount) {
            // 账号已存在，更新 token 信息
            await supabaseAdmin
              .from('accounts')
              .update({
                access_token: account.access_token,
                refresh_token: account.refresh_token,
                expires_at: account.expires_at,
                token_type: account.token_type,
                scope: account.scope,
                id_token: account.id_token,
              })
              .eq('provider_type', providerType)
              .eq('provider_account_id', providerAccountId);
            
            // 将已存在的 user_id 赋值给 user 对象
            user.id = existingAccount.user_id;
            return true;
          }
          
          // 2. 新用户，检查是否可以通过邮箱关联现有账号
          let userId: string;
          
          if (user.email) {
            const { data: existingUser } = await supabaseAdmin
              .from('users')
              .select('id')
              .eq('email', user.email)
              .single();
            
            if (existingUser) {
              // 邮箱已存在，关联到现有账号
              userId = existingUser.id;
            } else {
              // 创建新用户
              const { data: newUser, error } = await supabaseAdmin
                .from('users')
                .insert({
                  email: user.email,
                  nickname: user.name || undefined,
                  avatar_url: user.image || undefined,
                  email_verified: true, // OAuth 邮箱默认已验证
                })
                .select('id')
                .single();
              
              if (error || !newUser) {
                console.error('创建用户失败:', error);
                return false;
              }
              
              userId = newUser.id;
            }
          } else {
            // 没有邮箱的 OAuth（如微信、QQ），创建新用户
            const { data: newUser, error } = await supabaseAdmin
              .from('users')
              .insert({
                nickname: user.name || undefined,
                avatar_url: user.image || undefined,
              })
              .select('id')
              .single();
            
            if (error || !newUser) {
              console.error('创建用户失败:', error);
              return false;
            }
            
            userId = newUser.id;
          }
          
          // 3. 创建 OAuth 账号关联
          await supabaseAdmin
            .from('accounts')
            .insert({
              user_id: userId,
              provider_type: providerType,
              provider_account_id: providerAccountId,
              provider_account_email: user.email || undefined,
              access_token: account.access_token,
              refresh_token: account.refresh_token,
              expires_at: account.expires_at,
              token_type: account.token_type,
              scope: account.scope,
              id_token: account.id_token,
            });
          
          user.id = userId;
          return true;
        }
        
        // Credentials 登录由 authorize 函数处理
        return true;
      } catch (error) {
        console.error('登录处理错误:', error);
        return false;
      }
    },
  },
  
  events: {
    async createUser({ user }) {
      // 用户创建后，初始化用户设置
      await supabaseAdmin
        .from('user_settings')
        .insert({
          user_id: user.id,
          notification_enabled: true,
          notification_time: '20:00:00',
        });
    },
  },
});

/**
 * 邮箱/手机号密码登录验证
 */
export async function authenticateWithPassword(
  identifier: string,
  password: string
): Promise<User | null> {
  try {
    // 判断是邮箱还是手机号
    const isEmail = identifier.includes('@');
    
    const query = supabaseAdmin
      .from('users')
      .select('*')
      .limit(1);
    
    if (isEmail) {
      query.eq('email', identifier);
    } else {
      query.eq('phone', identifier);
    }
    
    const { data: user, error } = await query.single();
    
    if (error || !user) {
      return null;
    }
    
    // 获取密码（需要从 accounts 表获取，因为密码存储在那里）
    const { data: account } = await supabaseAdmin
      .from('accounts')
      .select('access_token') // 这里 access_token 用来存储加密后的密码
      .eq('user_id', user.id)
      .eq('provider_type', isEmail ? 'email' : 'phone')
      .single();
    
    if (!account || !account.access_token) {
      return null;
    }
    
    // 验证密码
    const isPasswordValid = await bcrypt.compare(password, account.access_token);
    
    if (!isPasswordValid) {
      return null;
    }
    
    return user;
  } catch (error) {
    console.error('密码验证错误:', error);
    return null;
  }
}

/**
 * 验证码登录验证
 */
export async function authenticateWithCode(
  phone: string,
  code: string
): Promise<User | null> {
  try {
    // 验证验证码
    const { data: verificationCode, error: codeError } = await supabaseAdmin
      .from('verification_codes')
      .select('*')
      .eq('contact', phone)
      .eq('code', code)
      .eq('code_type', 'phone_login')
      .eq('is_used', false)
      .gt('expires_at', new Date().toISOString())
      .order('created_at', { ascending: false })
      .limit(1)
      .single();
    
    if (codeError || !verificationCode) {
      return null;
    }
    
    // 标记验证码为已使用
    await supabaseAdmin
      .from('verification_codes')
      .update({ is_used: true })
      .eq('id', verificationCode.id);
    
    // 查找或创建用户
    let { data: user } = await supabaseAdmin
      .from('users')
      .select('*')
      .eq('phone', phone)
      .single();
    
    if (!user) {
      // 创建新用户
      const { data: newUser, error: createError } = await supabaseAdmin
        .from('users')
        .insert({
          phone,
          phone_verified: true,
        })
        .select('*')
        .single();
      
      if (createError || !newUser) {
        return null;
      }
      
      user = newUser;
      
      // 创建 phone 账号关联
      await supabaseAdmin
        .from('accounts')
        .insert({
          user_id: user.id,
          provider_type: 'phone',
          provider_account_id: phone,
        });
    }
    
    return user;
  } catch (error) {
    console.error('验证码验证错误:', error);
    return null;
  }
}
