/**
 * SwiftUI 应用数据模型兼容类型定义
 * 用于 API 层支持 SwiftUI 的数据结构
 */

/**
 * SwiftUI ExamPlan 对应的 API 响应格式
 */
export interface SwiftUIExamPlan {
  id: string;
  selectedExams: ExamSubjectData[];
  examDate: string; // ISO 8601 date string
  scoreSettings: Record<string, ScoreSetting>;
  studyLevel: 'beginner' | 'intermediate' | 'advanced';
  dailyAvailableHours: number;
  createdAt: string;
}

/**
 * 考试科目数据（对应 SwiftUI ExamSubject）
 */
export interface ExamSubjectData {
  id: string;
  name: string;
  category: string;
  minScore: number;
  maxScore: number;
  scoreStep: number;
  unit: string;
}

/**
 * 分数设定（对应 SwiftUI ScoreSetting）
 */
export interface ScoreSetting {
  currentScore: number;
  targetScore: number;
}

/**
 * SwiftUI StudySchedule 对应的 API 响应格式
 */
export interface SwiftUIStudySchedule {
  id: string;
  planId: string;
  phases: PhaseScheduleData[];
}

/**
 * 学习阶段数据（对应 SwiftUI PhaseSchedule）
 */
export interface PhaseScheduleData {
  id: string;
  phase: 'foundation' | 'breakthrough' | 'sprint';
  phaseName: string;
  startDate: string;
  endDate: string;
  dailyTasks: string[];
}

/**
 * SwiftUI DailyCheckIn 对应的 API 响应格式
 */
export interface SwiftUIDailyCheckIn {
  id: string;
  planId: string;
  date: string; // ISO 8601 date string
  studyHours: number;
  completedTasks: string[];
  notes: string;
  mood?: 'great' | 'good' | 'normal' | 'tired';
}

/**
 * 从数据库 ExamPlan 转换为 SwiftUI 格式
 */
export function convertToSwiftUIExamPlan(dbPlan: any, scores: any[], subjects: any[]): SwiftUIExamPlan {
  // 构建 scoreSettings
  const scoreSettings: Record<string, ScoreSetting> = {};
  scores.forEach((score) => {
    scoreSettings[score.exam_subject_id] = {
      currentScore: parseFloat(score.current_score),
      targetScore: parseFloat(score.target_score),
    };
  });

  return {
    id: dbPlan.id,
    selectedExams: subjects.map((subj) => ({
      id: subj.id,
      name: subj.name,
      category: subj.category,
      minScore: parseFloat(subj.min_score),
      maxScore: parseFloat(subj.max_score),
      scoreStep: parseFloat(subj.score_step),
      unit: subj.unit,
    })),
    examDate: dbPlan.exam_date,
    scoreSettings,
    studyLevel: dbPlan.study_level as 'beginner' | 'intermediate' | 'advanced',
    dailyAvailableHours: parseFloat(dbPlan.daily_available_hours || dbPlan.daily_study_hours),
    createdAt: dbPlan.created_at,
  };
}

/**
 * 从 SwiftUI ExamPlan 转换为数据库格式
 */
export function convertFromSwiftUIExamPlan(swiftPlan: SwiftUIExamPlan) {
  return {
    plan: {
      plan_name: swiftPlan.selectedExams.map((e) => e.name).join(', '),
      exam_date: swiftPlan.examDate,
      study_level: swiftPlan.studyLevel,
      daily_available_hours: swiftPlan.dailyAvailableHours,
      selected_exams: swiftPlan.selectedExams, // JSONB
    },
    scores: Object.entries(swiftPlan.scoreSettings).map(([examId, setting]) => ({
      exam_subject_id: examId,
      current_score: setting.currentScore,
      target_score: setting.targetScore,
    })),
  };
}
