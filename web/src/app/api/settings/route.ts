/**
 * 用户设置 API
 * GET: 获取用户设置
 * PUT: 更新用户设置
 */

import { NextRequest, NextResponse } from 'next/server';
import { auth } from '@/../../auth';
import { supabaseAdmin } from '@/lib/supabase';

/**
 * 获取用户设置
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

    const { data: settings, error } = await supabaseAdmin
      .from('user_settings')
      .select('*')
      .eq('user_id', session.user.id)
      .single();

    if (error && error.code !== 'PGRST116') {
      // PGRST116 表示未找到记录
      console.error('获取用户设置失败:', error);
      return NextResponse.json(
        { success: false, message: '获取失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      settings: settings || null,
    });
  } catch (error) {
    console.error('获取用户设置错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 更新用户设置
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

    const updateData = await request.json();

    // 不允许更新 user_id
    delete updateData.user_id;
    delete updateData.id;

    // 使用 upsert 确保记录存在
    const { data: settings, error } = await supabaseAdmin
      .from('user_settings')
      .upsert(
        {
          user_id: session.user.id,
          ...updateData,
        },
        {
          onConflict: 'user_id',
        }
      )
      .select()
      .single();

    if (error) {
      console.error('更新用户设置失败:', error);
      return NextResponse.json(
        { success: false, message: '更新失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      message: '设置已更新',
      settings,
    });
  } catch (error) {
    console.error('更新用户设置错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
