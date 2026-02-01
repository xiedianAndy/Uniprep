/**
 * 打卡记录 API
 * GET: 获取打卡记录
 * POST: 创建打卡记录
 */

import { NextRequest, NextResponse } from 'next/server';
import { auth } from '@/../../auth';
import { supabaseAdmin } from '@/lib/supabase';

/**
 * 获取打卡记录
 */
export async function GET(request: NextRequest) {
  try {
    const session = await auth();

    if (!session || !session.user) {
      return NextResponse.json(
        { success: false, message: '未登录' },
        { status: 401 }
      );
    }

    const { searchParams } = new URL(request.url);
    const planId = searchParams.get('plan_id');
    const startDate = searchParams.get('start_date');
    const endDate = searchParams.get('end_date');

    let query = supabaseAdmin
      .from('check_ins')
      .select('*')
      .eq('user_id', session.user.id)
      .order('check_in_date', { ascending: false });

    if (planId) {
      query = query.eq('plan_id', planId);
    }

    if (startDate) {
      query = query.gte('check_in_date', startDate);
    }

    if (endDate) {
      query = query.lte('check_in_date', endDate);
    }

    const { data: checkIns, error } = await query;

    if (error) {
      console.error('获取打卡记录失败:', error);
      return NextResponse.json(
        { success: false, message: '获取失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      checkIns: checkIns || [],
    });
  } catch (error) {
    console.error('获取打卡记录错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 创建打卡记录
 */
export async function POST(request: NextRequest) {
  try {
    const session = await auth();

    if (!session || !session.user) {
      return NextResponse.json(
        { success: false, message: '未登录' },
        { status: 401 }
      );
    }

    const { plan_id, check_in_date, study_hours, mood, completed_tasks, notes } =
      await request.json();

    // 验证必填字段
    if (!plan_id || !check_in_date || study_hours === undefined) {
      return NextResponse.json(
        { success: false, message: '缺少必填字段' },
        { status: 400 }
      );
    }

    // 验证计划是否属于当前用户
    const { data: plan } = await supabaseAdmin
      .from('exam_plans')
      .select('id')
      .eq('id', plan_id)
      .eq('user_id', session.user.id)
      .single();

    if (!plan) {
      return NextResponse.json(
        { success: false, message: '计划不存在或无权限' },
        { status: 403 }
      );
    }

    // 创建或更新打卡记录（同一天只能有一条记录）
    const { data: checkIn, error } = await supabaseAdmin
      .from('check_ins')
      .upsert(
        {
          user_id: session.user.id,
          plan_id,
          check_in_date,
          study_hours,
          mood: mood || null,
          completed_tasks: completed_tasks || null,
          notes: notes || null,
        },
        {
          onConflict: 'user_id,plan_id,check_in_date',
        }
      )
      .select()
      .single();

    if (error) {
      console.error('创建打卡记录失败:', error);
      return NextResponse.json(
        { success: false, message: '打卡失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      message: '打卡成功',
      checkIn,
    });
  } catch (error) {
    console.error('创建打卡记录错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
