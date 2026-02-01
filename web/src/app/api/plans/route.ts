/**
 * 备考计划 API
 * GET: 获取用户的所有计划
 * POST: 创建新计划
 */

import { NextRequest, NextResponse } from 'next/server';
import { auth } from '@/../../auth';
import { supabaseAdmin } from '@/lib/supabase';
import type { ExamPlan } from '@/types/database';

/**
 * 获取用户的所有备考计划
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
    const activeOnly = searchParams.get('active') === 'true';

    let query = supabaseAdmin
      .from('exam_plans')
      .select('*')
      .eq('user_id', session.user.id)
      .order('created_at', { ascending: false });

    if (activeOnly) {
      query = query.eq('is_active', true);
    }

    const { data: plans, error } = await query;

    if (error) {
      console.error('获取计划失败:', error);
      return NextResponse.json(
        { success: false, message: '获取失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      plans: plans || [],
    });
  } catch (error) {
    console.error('获取计划错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 创建新的备考计划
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

    const planData = await request.json();

    // 验证必填字段
    const requiredFields = [
      'plan_name',
      'exam_type',
      'exam_subjects',
      'current_score',
      'target_score',
      'exam_date',
      'daily_study_hours',
      'study_level',
      'phase1_start_date',
      'phase1_end_date',
      'phase1_hours',
      'phase2_start_date',
      'phase2_end_date',
      'phase2_hours',
      'phase3_start_date',
      'phase3_end_date',
      'phase3_hours',
    ];

    for (const field of requiredFields) {
      if (planData[field] === undefined || planData[field] === null) {
        return NextResponse.json(
          { success: false, message: `缺少必填字段: ${field}` },
          { status: 400 }
        );
      }
    }

    // 创建计划
    const { data: plan, error } = await supabaseAdmin
      .from('exam_plans')
      .insert({
        ...planData,
        user_id: session.user.id,
      })
      .select()
      .single();

    if (error) {
      console.error('创建计划失败:', error);
      return NextResponse.json(
        { success: false, message: '创建失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      message: '计划创建成功',
      plan,
    });
  } catch (error) {
    console.error('创建计划错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
