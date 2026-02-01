/**
 * 单个备考计划 API
 * GET: 获取计划详情
 * PUT: 更新计划
 * DELETE: 删除计划
 */

import { NextRequest, NextResponse } from 'next/server';
import { auth } from '@/../../auth';
import { supabaseAdmin } from '@/lib/supabase';

interface RouteParams {
  params: {
    id: string;
  };
}

/**
 * 获取单个计划详情
 */
export async function GET(
  request: NextRequest,
  { params }: RouteParams
) {
  try {
    const session = await auth();

    if (!session || !session.user) {
      return NextResponse.json(
        { success: false, message: '未登录' },
        { status: 401 }
      );
    }

    const { data: plan, error } = await supabaseAdmin
      .from('exam_plans')
      .select('*')
      .eq('id', params.id)
      .eq('user_id', session.user.id)
      .single();

    if (error || !plan) {
      return NextResponse.json(
        { success: false, message: '计划不存在' },
        { status: 404 }
      );
    }

    // 获取该计划的打卡记录
    const { data: checkIns } = await supabaseAdmin
      .from('check_ins')
      .select('*')
      .eq('plan_id', params.id)
      .order('check_in_date', { ascending: false });

    return NextResponse.json({
      success: true,
      plan: {
        ...plan,
        checkIns: checkIns || [],
      },
    });
  } catch (error) {
    console.error('获取计划详情错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 更新计划
 */
export async function PUT(
  request: NextRequest,
  { params }: RouteParams
) {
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

    const { data: plan, error } = await supabaseAdmin
      .from('exam_plans')
      .update(updateData)
      .eq('id', params.id)
      .eq('user_id', session.user.id)
      .select()
      .single();

    if (error) {
      console.error('更新计划失败:', error);
      return NextResponse.json(
        { success: false, message: '更新失败' },
        { status: 500 }
      );
    }

    if (!plan) {
      return NextResponse.json(
        { success: false, message: '计划不存在或无权限' },
        { status: 404 }
      );
    }

    return NextResponse.json({
      success: true,
      message: '更新成功',
      plan,
    });
  } catch (error) {
    console.error('更新计划错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 删除计划
 */
export async function DELETE(
  request: NextRequest,
  { params }: RouteParams
) {
  try {
    const session = await auth();

    if (!session || !session.user) {
      return NextResponse.json(
        { success: false, message: '未登录' },
        { status: 401 }
      );
    }

    const { error } = await supabaseAdmin
      .from('exam_plans')
      .delete()
      .eq('id', params.id)
      .eq('user_id', session.user.id);

    if (error) {
      console.error('删除计划失败:', error);
      return NextResponse.json(
        { success: false, message: '删除失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      message: '计划已删除',
    });
  } catch (error) {
    console.error('删除计划错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
