/**
 * 账号关联 API
 * 允许用户将多个第三方账号关联到同一个用户
 */

import { NextRequest, NextResponse } from 'next/server';
import { auth } from '@/../../auth';
import { supabaseAdmin } from '@/lib/supabase';
import type { Account } from '@/types/database';

export async function POST(request: NextRequest) {
  try {
    // 验证用户登录状态
    const session = await auth();
    
    if (!session || !session.user) {
      return NextResponse.json(
        { success: false, message: '请先登录' },
        { status: 401 }
      );
    }
    
    const { 
      provider, 
      providerAccountId, 
      linkMethod, 
      linkValue 
    } = await request.json();
    
    if (!provider || !providerAccountId || !linkMethod || !linkValue) {
      return NextResponse.json(
        { success: false, message: '参数缺失' },
        { status: 400 }
      );
    }
    
    // 1. 检查目标账号是否已被其他用户使用
    const { data: existingAccount } = await supabaseAdmin
      .from('accounts')
      .select('user_id')
      .eq('provider_type', provider)
      .eq('provider_account_id', providerAccountId)
      .single();
    
    if (existingAccount) {
      if (existingAccount.user_id === session.user.id) {
        return NextResponse.json(
          { success: false, message: '该账号已关联到当前用户' },
          { status: 400 }
        );
      } else {
        return NextResponse.json(
          { success: false, message: '该账号已被其他用户使用' },
          { status: 409 }
        );
      }
    }
    
    // 2. 验证关联方式（通过邮箱或手机号）
    const currentUserId = session.user.id;
    
    const { data: currentUser } = await supabaseAdmin
      .from('users')
      .select('email, phone')
      .eq('id', currentUserId)
      .single();
    
    if (!currentUser) {
      return NextResponse.json(
        { success: false, message: '用户不存在' },
        { status: 404 }
      );
    }
    
    // 验证关联凭证
    let isValid = false;
    
    if (linkMethod === 'email' && currentUser.email === linkValue) {
      isValid = true;
    } else if (linkMethod === 'phone' && currentUser.phone === linkValue) {
      isValid = true;
    }
    
    if (!isValid) {
      return NextResponse.json(
        { success: false, message: '关联凭证不匹配' },
        { status: 400 }
      );
    }
    
    // 3. 创建账号关联
    const { error } = await supabaseAdmin
      .from('accounts')
      .insert({
        user_id: currentUserId,
        provider_type: provider as Account['provider_type'],
        provider_account_id: providerAccountId,
      });
    
    if (error) {
      console.error('创建账号关联失败:', error);
      return NextResponse.json(
        { success: false, message: '关联失败，请稍后重试' },
        { status: 500 }
      );
    }
    
    // 4. 查询用户所有已关联的账号
    const { data: linkedAccounts } = await supabaseAdmin
      .from('accounts')
      .select('provider_type, provider_account_id, created_at')
      .eq('user_id', currentUserId);
    
    return NextResponse.json({
      success: true,
      message: '账号关联成功',
      linkedAccounts: linkedAccounts || [],
    });
  } catch (error) {
    console.error('账号关联错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 获取用户已关联的所有账号
 */
export async function GET() {
  try {
    const session = await auth();
    
    if (!session || !session.user) {
      return NextResponse.json(
        { success: false, message: '请先登录' },
        { status: 401 }
      );
    }
    
    const { data: linkedAccounts } = await supabaseAdmin
      .from('accounts')
      .select('provider_type, provider_account_id, created_at')
      .eq('user_id', session.user.id);
    
    return NextResponse.json({
      success: true,
      linkedAccounts: linkedAccounts || [],
    });
  } catch (error) {
    console.error('获取关联账号错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
