/**
 * 学习计划 API
 * 支持 SwiftUI StudySchedule 模型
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
 * 获取计划的学习计划（包含三个阶段）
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

    // 获取学习计划
    const { data: schedule } = await supabaseAdmin
      .from('study_schedules')
      .select('*')
      .eq('plan_id', params.id)
      .single();

    if (!schedule) {
      return NextResponse.json({
        success: true,
        schedule: null,
        message: '该计划尚未生成学习计划',
      });
    }

    // 获取所有阶段
    const { data: phases, error } = await supabaseAdmin
      .from('study_phases')
      .select('*')
      .eq('schedule_id', schedule.id)
      .order('start_date', { ascending: true });

    if (error) {
      console.error('获取学习阶段失败:', error);
      return NextResponse.json(
        { success: false, message: '获取失败' },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      schedule: {
        ...schedule,
        phases: phases || [],
      },
    });
  } catch (error) {
    console.error('获取学习计划错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}

/**
 * 创建或更新学习计划（包含三个阶段）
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

    const { phases } = await request.json();

    if (!Array.isArray(phases) || phases.length !== 3) {
      return NextResponse.json(
        { success: false, message: '必须提供 3 个阶段' },
        { status: 400 }
      );
    }

    // 验证阶段数据
    const validPhaseTypes = ['foundation', 'breakthrough', 'sprint'];
    for (const phase of phases) {
      if (!validPhaseTypes.includes(phase.phase)) {
        return NextResponse.json(
          { success: false, message: `无效的阶段类型: ${phase.phase}` },
          { status: 400 }
        );
      }

      if (!phase.start_date || !phase.end_date || !phase.phase_name) {
        return NextResponse.json(
          { success: false, message: '阶段数据不完整' },
          { status: 400 }
        );
      }
    }

    // 创建或更新学习计划
    const { data: schedule, error: scheduleError } = await supabaseAdmin
      .from('study_schedules')
      .upsert(
        {
          plan_id: params.id,
        },
        {
          onConflict: 'plan_id',
        }
      )
      .select()
      .single();

    if (scheduleError || !schedule) {
      console.error('创建学习计划失败:', scheduleError);
      return NextResponse.json(
        { success: false, message: '创建学习计划失败' },
        { status: 500 }
      );
    }

    // 删除旧的阶段记录
    await supabaseAdmin
      .from('study_phases')
      .delete()
      .eq('schedule_id', schedule.id);

    // 插入新的阶段记录
    const phaseRecords = phases.map((phase: any) => ({
      schedule_id: schedule.id,
      phase_type: phase.phase,
      phase_name: phase.phase_name || phase.phase,
      start_date: phase.start_date,
      end_date: phase.end_date,
      daily_tasks: phase.daily_tasks || [],
    }));

    const { error: phasesError } = await supabaseAdmin
      .from('study_phases')
      .insert(phaseRecords);

    if (phasesError) {
      console.error('保存学习阶段失败:', phasesError);
      return NextResponse.json(
        { success: false, message: '保存学习阶段失败' },
        { status: 500 }
      );
    }

    // 获取完整的计划信息
    const { data: allPhases } = await supabaseAdmin
      .from('study_phases')
      .select('*')
      .eq('schedule_id', schedule.id)
      .order('start_date', { ascending: true });

    return NextResponse.json({
      success: true,
      message: '学习计划已保存',
      schedule: {
        ...schedule,
        phases: allPhases || [],
      },
    });
  } catch (error) {
    console.error('保存学习计划错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
