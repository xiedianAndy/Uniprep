/**
 * 仪表盘页面
 * 登录后的主页
 */

import { auth } from '@/../../auth';
import { redirect } from 'next/navigation';
import { supabaseAdmin } from '@/lib/supabase';

export default async function DashboardPage() {
  const session = await auth();

  if (!session || !session.user) {
    redirect('/auth/signin');
  }

  // 获取用户信息
  const { data: user } = await supabaseAdmin
    .from('users')
    .select('*')
    .eq('id', session.user.id)
    .single();

  // 获取用户的活跃计划
  const { data: activePlans } = await supabaseAdmin
    .from('exam_plans')
    .select('*')
    .eq('user_id', session.user.id)
    .eq('is_active', true)
    .order('created_at', { ascending: false });

  return (
    <div className="min-h-screen bg-gradient-to-br from-blue-50 via-white to-purple-50">
      <div className="container mx-auto px-4 py-8">
        {/* 欢迎标题 */}
        <div className="mb-8">
          <h1 className="text-3xl font-bold text-gray-900 mb-2">
            欢迎回来，{user?.nickname || '学习者'}！
          </h1>
          <p className="text-gray-600">
            继续您的备考之旅
          </p>
        </div>

        {/* 用户信息卡片 */}
        <div className="bg-white rounded-2xl shadow-lg p-6 mb-6">
          <div className="flex items-center gap-4">
            <div className="w-16 h-16 rounded-full bg-gradient-to-br from-blue-500 to-purple-500 flex items-center justify-center text-white text-2xl font-bold">
              {user?.nickname?.[0] || user?.email?.[0] || '?'}
            </div>
            <div>
              <h2 className="text-xl font-semibold">
                {user?.nickname || '未设置昵称'}
              </h2>
              <p className="text-gray-600">
                {user?.email || user?.phone || '未绑定联系方式'}
              </p>
            </div>
          </div>
        </div>

        {/* 活跃计划 */}
        <div className="bg-white rounded-2xl shadow-lg p-6">
          <h2 className="text-2xl font-bold mb-4">我的备考计划</h2>
          
          {activePlans && activePlans.length > 0 ? (
            <div className="space-y-4">
              {activePlans.map((plan) => (
                <div
                  key={plan.id}
                  className="border border-gray-200 rounded-lg p-4 hover:shadow-md transition-shadow"
                >
                  <h3 className="font-semibold text-lg mb-2">
                    {plan.plan_name}
                  </h3>
                  <div className="grid grid-cols-2 gap-4 text-sm text-gray-600">
                    <div>
                      <span className="font-medium">考试类型：</span>
                      {plan.exam_type}
                    </div>
                    <div>
                      <span className="font-medium">考试日期：</span>
                      {new Date(plan.exam_date).toLocaleDateString('zh-CN')}
                    </div>
                    <div>
                      <span className="font-medium">当前分数：</span>
                      {plan.current_score}
                    </div>
                    <div>
                      <span className="font-medium">目标分数：</span>
                      {plan.target_score}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <div className="text-center py-12">
              <p className="text-gray-500 mb-4">
                您还没有创建备考计划
              </p>
              <p className="text-sm text-gray-400">
                请在 iOS 应用中创建您的第一个计划
              </p>
            </div>
          )}
        </div>

        {/* API 信息 */}
        <div className="mt-6 bg-blue-50 rounded-xl p-6">
          <h3 className="font-semibold text-blue-900 mb-2">
            🔗 API 已就绪
          </h3>
          <p className="text-sm text-blue-700">
            您的账户系统已配置完成。现在可以在 iOS 应用中使用所有功能，包括：
            备考计划管理、打卡记录、数据同步等。
          </p>
        </div>
      </div>
    </div>
  );
}
