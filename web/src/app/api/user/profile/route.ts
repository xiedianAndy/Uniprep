/**
 * 用户信息 API
 * GET: 获取用户信息
 * PUT: 更新用户信息
 */

import { NextRequest, NextResponse } from 'next/server';
import { auth } from '@/../../auth';
import { supabaseAdmin } from '@/lib/supabase';

/**
 * 获取当前用户信息
 */
export async function GET() {
  try {
    const session = await auth();

    if (!session || !session.user) {
      return NextResponse.json(
        { success: false, message: '未登录' },
        { status: 401 }
      );
    }

    const { data: user, error } = await supabaseAdmin
      .from('users')
      .select('id, email, phone, nickname, avatar_url, created_at')
      .eq('id', session.user.id)
      .single();

    if (error || !user) {
      return NextResponse.json(
        { success: false, message: '用户不存在' },
        { status: 404 }
      );
    }

    // 获取用户设置
    const { data: settings } = await supabaseAdmin
      .from('user_settings')
      .select('*')
      .eq('user_id', user.id)
      .single();

    // 获取已关联的账号
    const { data: linkedAccounts } = await supabaseAdmin
      .from('accounts')
      .select('provider_type')
      .eq('user_id', user.id);

    return NextResponse.json({
      success: true,
      user: {
        ...user,
        settings,
        linkedAccounts: linkedAccounts?.map((a) => a.provider_type) || [],
      },
    });
  } catch (error) {
    console.error('获取用户信息错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 更新用户信息
 */
export async function PUT(request: NextRequest) {
  try {
    const session = await auth();

    if (!session || !session.user) {
      return NextResponse.json(
        { success: false, message: '未登录' },
        { status: 401 }
      );
    }

    const { nickname, avatar_url } = await request.json();

    const updateData: any = {};
    if (nickname !== undefined) updateData.nickname = nickname;
    if (avatar_url !== undefined) updateData.avatar_url = avatar_url;

    if (Object.keys(updateData).length === 0) {
      return NextResponse.json(
        { success: false, message: '没有需要更新的字段' },
        { status: 400 }
      );
    }

    const { data: user, error } = await supabaseAdmin
      .from('users')
      .update(updateData)
      .eq('id', session.user.id)
      .select()
      .single();

    if (error) {
      console.error('更新用户信息失败:', error);
      return NextResponse.json(
        { success: false, message: '更新失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      message: '更新成功',
      user,
    });
  } catch (error) {
    console.error('更新用户信息错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
