/**
 * 考试计划分数 API
 * 支持 SwiftUI 模型的多考试分数设定
 */

import { NextRequest, NextResponse } from 'next/server';
import { auth } from '@/../../../../auth';
import { supabaseAdmin } from '@/lib/supabase';

interface RouteParams {
  params: {
    id: string;
  };
}

/**
 * 获取计划的所有考试分数设定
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

    // 验证计划属于当前用户
    const { data: plan } = await supabaseAdmin
      .from('exam_plans')
      .select('id')
      .eq('id', params.id)
      .eq('user_id', session.user.id)
      .single();

    if (!plan) {
      return NextResponse.json(
        { success: false, message: '计划不存在或无权限' },
        { status: 404 }
      );
    }

    // 获取所有分数设定
    const { data: scores, error } = await supabaseAdmin
      .from('exam_plan_scores')
      .select('*')
      .eq('plan_id', params.id);

    if (error) {
      console.error('获取分数设定失败:', error);
      return NextResponse.json(
        { success: false, message: '获取失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      scores: scores || [],
    });
  } catch (error) {
    console.error('获取分数设定错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 批量创建或更新考试分数设定
 */
export async function POST(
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

    // 验证计划属于当前用户
    const { data: plan } = await supabaseAdmin
      .from('exam_plans')
      .select('id')
      .eq('id', params.id)
      .eq('user_id', session.user.id)
      .single();

    if (!plan) {
      return NextResponse.json(
        { success: false, message: '计划不存在或无权限' },
        { status: 404 }
      );
    }

    const { scores } = await request.json();

    if (!Array.isArray(scores)) {
      return NextResponse.json(
        { success: false, message: 'scores 必须是数组' },
        { status: 400 }
      );
    }

    // 验证每个分数记录
    for (const score of scores) {
      if (!score.exam_subject_id || score.current_score === undefined || score.target_score === undefined) {
        return NextResponse.json(
          { success: false, message: '分数记录格式无效' },
          { status: 400 }
        );
      }
    }

    // 使用 upsert 批量插入/更新
    const scoreRecords = scores.map((score: any) => ({
      plan_id: params.id,
      exam_subject_id: score.exam_subject_id,
      current_score: score.current_score,
      target_score: score.target_score,
    }));

    const { error } = await supabaseAdmin
      .from('exam_plan_scores')
      .upsert(scoreRecords, {
        onConflict: 'plan_id,exam_subject_id',
      });

    if (error) {
      console.error('保存分数设定失败:', error);
      return NextResponse.json(
        { success: false, message: '保存失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      message: '分数设定已保存',
    });
  } catch (error) {
    console.error('保存分数设定错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 删除计划的某个考试分数设定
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

    const { searchParams } = new URL(request.url);
    const examSubjectId = searchParams.get('exam_subject_id');

    if (!examSubjectId) {
      return NextResponse.json(
        { success: false, message: '缺少 exam_subject_id 参数' },
        { status: 400 }
      );
    }

    // 验证计划属于当前用户
    const { data: plan } = await supabaseAdmin
      .from('exam_plans')
      .select('id')
      .eq('id', params.id)
      .eq('user_id', session.user.id)
      .single();

    if (!plan) {
      return NextResponse.json(
        { success: false, message: '计划不存在或无权限' },
        { status: 404 }
      );
    }

    const { error } = await supabaseAdmin
      .from('exam_plan_scores')
      .delete()
      .eq('plan_id', params.id)
      .eq('exam_subject_id', examSubjectId);

    if (error) {
      console.error('删除分数设定失败:', error);
      return NextResponse.json(
        { success: false, message: '删除失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      message: '分数设定已删除',
    });
  } catch (error) {
    console.error('删除分数设定错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
