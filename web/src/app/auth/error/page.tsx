/**
 * 认证错误页面
 */

'use client';

import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { AlertCircle } from 'lucide-react';

export default function AuthErrorPage() {
  const searchParams = useSearchParams();
  const error = searchParams.get('error');

  const errorMessages: Record<string, string> = {
    Configuration: '服务器配置错误，请联系管理员',
    AccessDenied: '访问被拒绝，您没有权限',
    Verification: '验证失败，请重试',
    Default: '登录失败，请稍后重试',
  };

  const errorMessage = error ? errorMessages[error] || errorMessages.Default : errorMessages.Default;

  return (
    <div className="min-h-screen bg-gradient-to-br from-blue-50 via-white to-purple-50 flex items-center justify-center p-4">
      <div className="w-full max-w-md bg-white rounded-2xl shadow-xl p-8 text-center">
        <div className="inline-flex items-center justify-center w-16 h-16 rounded-full bg-red-100 text-red-600 mb-4">
          <AlertCircle className="h-8 w-8" />
        </div>
        
        <h1 className="text-2xl font-bold text-gray-900 mb-2">
          登录失败
        </h1>
        
        <p className="text-gray-600 mb-6">
          {errorMessage}
        </p>

        {error && (
          <div className="bg-gray-100 rounded-lg p-3 mb-6 text-sm text-gray-700">
            <span className="font-mono">错误代码: {error}</span>
          </div>
        )}

        <div className="space-y-3">
          <Button asChild className="w-full">
            <Link href="/auth/signin">
              返回登录页
            </Link>
          </Button>
          
          <Button asChild variant="outline" className="w-full">
            <Link href="/">
              返回首页
            </Link>
          </Button>
        </div>
      </div>
    </div>
  );
}
