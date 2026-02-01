/**
 * 登录页面
 * 支持所有登录方式
 */

'use client';

import { useState } from 'react';
import Link from 'next/link';
import { OAuthButtons } from '@/components/features/oauth-buttons';
import { PhoneLoginForm } from '@/components/features/phone-login-form';
import { EmailLoginForm } from '@/components/features/email-login-form';
import { Button } from '@/components/ui/button';
import { BookOpen } from 'lucide-react';

type LoginMethod = 'oauth' | 'phone' | 'email';

export default function SignInPage() {
  const [loginMethod, setLoginMethod] = useState<LoginMethod>('oauth');
  const [agreedToTerms, setAgreedToTerms] = useState(false);

  return (
    <div className="min-h-screen bg-gradient-to-br from-blue-50 via-white to-purple-50 flex items-center justify-center p-4">
      <div className="w-full max-w-md">
        {/* Logo 和标题 */}
        <div className="text-center mb-8">
          <div className="inline-flex items-center justify-center w-16 h-16 rounded-2xl bg-gradient-to-br from-blue-500 to-blue-600 text-white mb-4 shadow-lg">
            <BookOpen className="h-8 w-8" />
          </div>
          <h1 className="text-3xl font-bold text-gray-900 mb-2">
            欢迎来到 Uniprep
          </h1>
          <p className="text-gray-600">
            智能备考规划，助你高效学习
          </p>
        </div>

        {/* 主登录卡片 */}
        <div className="bg-white rounded-2xl shadow-xl p-8">
          {/* 登录方式切换 */}
          <div className="flex gap-2 mb-6 p-1 bg-gray-100 rounded-lg">
            <Button
              variant={loginMethod === 'oauth' ? 'default' : 'ghost'}
              className="flex-1"
              onClick={() => setLoginMethod('oauth')}
            >
              快速登录
            </Button>
            <Button
              variant={loginMethod === 'phone' ? 'default' : 'ghost'}
              className="flex-1"
              onClick={() => setLoginMethod('phone')}
            >
              验证码
            </Button>
            <Button
              variant={loginMethod === 'email' ? 'default' : 'ghost'}
              className="flex-1"
              onClick={() => setLoginMethod('email')}
            >
              密码登录
            </Button>
          </div>

          {/* 登录表单区域 */}
          <div className="space-y-4">
            {loginMethod === 'oauth' && (
              <div>
                <p className="text-sm text-gray-600 mb-4 text-center">
                  选择您喜欢的方式登录
                </p>
                <OAuthButtons />
              </div>
            )}

            {loginMethod === 'phone' && (
              <div>
                <p className="text-sm text-gray-600 mb-4 text-center">
                  使用手机号验证码登录
                </p>
                <PhoneLoginForm />
              </div>
            )}

            {loginMethod === 'email' && (
              <div>
                <p className="text-sm text-gray-600 mb-4 text-center">
                  使用邮箱或手机号密码登录
                </p>
                <EmailLoginForm />
              </div>
            )}
          </div>

          {/* 用户协议 */}
          <div className="mt-6">
            <label className="flex items-start gap-2 cursor-pointer">
              <input
                type="checkbox"
                checked={agreedToTerms}
                onChange={(e) => setAgreedToTerms(e.target.checked)}
                className="mt-1 h-4 w-4 rounded border-gray-300 text-blue-600 focus:ring-blue-500"
              />
              <span className="text-sm text-gray-600">
                我已阅读并同意{' '}
                <Link
                  href="/terms"
                  className="text-blue-600 hover:text-blue-700 underline"
                >
                  《用户协议》
                </Link>
                {' '}和{' '}
                <Link
                  href="/privacy"
                  className="text-blue-600 hover:text-blue-700 underline"
                >
                  《隐私政策》
                </Link>
              </span>
            </label>
          </div>

          {/* 注册链接 */}
          <div className="mt-6 text-center">
            <p className="text-sm text-gray-600">
              还没有账号？{' '}
              <Link
                href="/auth/register"
                className="text-blue-600 hover:text-blue-700 font-medium"
              >
                立即注册
              </Link>
            </p>
          </div>
        </div>

        {/* 页脚信息 */}
        <div className="mt-8 text-center">
          <p className="text-xs text-gray-500">
            登录即表示您同意我们的服务条款和隐私政策
          </p>
          <p className="text-xs text-gray-400 mt-2">
            © 2026 Uniprep. All rights reserved.
          </p>
        </div>
      </div>

      {/* 登录中遮罩（可选） */}
      {!agreedToTerms && loginMethod !== 'oauth' && (
        <div className="fixed inset-0 bg-black/20 backdrop-blur-sm flex items-center justify-center z-50 pointer-events-none">
          <div className="bg-white rounded-lg p-6 shadow-xl max-w-sm mx-4 pointer-events-auto">
            <p className="text-center text-gray-700">
              请先勾选用户协议和隐私政策
            </p>
          </div>
        </div>
      )}
    </div>
  );
}
