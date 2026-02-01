/**
 * 用户注册 API
 * 支持邮箱和手机号注册
 */

import { NextRequest, NextResponse } from 'next/server';
import { supabaseAdmin } from '@/lib/supabase';
import bcrypt from 'bcryptjs';

export async function POST(request: NextRequest) {
  try {
    const { email, phone, password, nickname } = await request.json();
    
    // 验证必填字段
    if ((!email && !phone) || !password) {
      return NextResponse.json(
        { success: false, message: '邮箱或手机号、密码为必填项' },
        { status: 400 }
      );
    }
    
    // 密码强度验证（至少 8 位，包含字母和数字）
    if (password.length < 8) {
      return NextResponse.json(
        { success: false, message: '密码长度至少为 8 位' },
        { status: 400 }
      );
    }
    
    if (!/^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*#?&]/.test(password)) {
      return NextResponse.json(
        { success: false, message: '密码必须包含字母和数字' },
        { status: 400 }
      );
    }
    
    // 检查用户是否已存在
    const query = supabaseAdmin.from('users').select('id');
    
    if (email) {
      query.eq('email', email);
    } else {
      query.eq('phone', phone);
    }
    
    const { data: existingUser } = await query.single();
    
    if (existingUser) {
      return NextResponse.json(
        { success: false, message: '该邮箱或手机号已被注册' },
        { status: 409 }
      );
    }
    
    // 加密密码
    const hashedPassword = await bcrypt.hash(password, 10);
    
    // 创建用户
    const { data: newUser, error: userError } = await supabaseAdmin
      .from('users')
      .insert({
        email: email || undefined,
        phone: phone || undefined,
        nickname: nickname || undefined,
        email_verified: false,
        phone_verified: false,
      })
      .select('id, email, phone, nickname, avatar_url')
      .single();
    
    if (userError || !newUser) {
      console.error('创建用户失败:', userError);
      return NextResponse.json(
        { success: false, message: '注册失败，请稍后重试' },
        { status: 500 }
      );
    }
    
    // 创建账号关联（存储加密后的密码）
    const { error: accountError } = await supabaseAdmin
      .from('accounts')
      .insert({
        user_id: newUser.id,
        provider_type: email ? 'email' : 'phone',
        provider_account_id: email || phone!,
        access_token: hashedPassword, // 使用 access_token 字段存储加密密码
      });
    
    if (accountError) {
      console.error('创建账号关联失败:', accountError);
      // 回滚：删除已创建的用户
      await supabaseAdmin.from('users').delete().eq('id', newUser.id);
      
      return NextResponse.json(
        { success: false, message: '注册失败，请稍后重试' },
        { status: 500 }
      );
    }
    
    // 初始化用户设置
    await supabaseAdmin
      .from('user_settings')
      .insert({
        user_id: newUser.id,
        notification_enabled: true,
        notification_time: '20:00:00',
      });
    
    return NextResponse.json({
      success: true,
      message: '注册成功',
      user: newUser,
    });
  } catch (error) {
    console.error('注册错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
