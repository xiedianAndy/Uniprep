/**
 * OAuth 登录按钮组件
 * 支持 Apple、Google、Facebook、微信、QQ
 */

'use client';

import { signIn } from 'next-auth/react';
import { Button } from '@/components/ui/button';
import { Apple, Chrome, Facebook } from 'lucide-react';

interface OAuthButtonsProps {
  callbackUrl?: string;
}

export function OAuthButtons({ callbackUrl = '/dashboard' }: OAuthButtonsProps) {
  const handleOAuthSignIn = async (provider: string) => {
    try {
      await signIn(provider, { callbackUrl });
    } catch (error) {
      console.error(`${provider} 登录失败:`, error);
    }
  };

  return (
    <div className="space-y-3">
      {/* Apple 登录 */}
      <Button
        variant="outline"
        className="w-full h-12 text-base font-medium"
        onClick={() => handleOAuthSignIn('apple')}
      >
        <Apple className="mr-2 h-5 w-5" />
        使用 Apple 登录
      </Button>

      {/* Google 登录 */}
      <Button
        variant="outline"
        className="w-full h-12 text-base font-medium"
        onClick={() => handleOAuthSignIn('google')}
      >
        <Chrome className="mr-2 h-5 w-5" />
        使用 Google 登录
      </Button>

      {/* Facebook 登录 */}
      <Button
        variant="outline"
        className="w-full h-12 text-base font-medium"
        onClick={() => handleOAuthSignIn('facebook')}
      >
        <Facebook className="mr-2 h-5 w-5 text-[#1877F2]" />
        使用 Facebook 登录
      </Button>

      {/* 微信登录 */}
      <Button
        variant="outline"
        className="w-full h-12 text-base font-medium border-[#07C160] text-[#07C160] hover:bg-[#07C160]/10"
        onClick={() => handleOAuthSignIn('wechat')}
      >
        <svg className="mr-2 h-5 w-5" viewBox="0 0 24 24" fill="currentColor">
          <path d="M8.5 11c.8 0 1.5-.7 1.5-1.5S9.3 8 8.5 8 7 8.7 7 9.5 7.7 11 8.5 11zm7 0c.8 0 1.5-.7 1.5-1.5S16.3 8 15.5 8 14 8.7 14 9.5s.7 1.5 1.5 1.5zm5.6 2c-.3-2.9-2.3-5.4-5.1-6.4-.6-.2-1.2-.3-1.9-.3-1.3 0-2.5.3-3.6.8C7 8.2 4.5 10.9 4.2 14.1c-.3 3.1 1.4 6 4.1 7.5.5.3 1.1.5 1.7.5.3 0 .5-.1.8-.2.9-.4 1.3-1.5.9-2.4-.4-.9-1.5-1.3-2.4-.9-.3.1-.5 0-.7-.1-1.3-.7-2.1-2.1-1.9-3.6.2-1.5 1.2-2.8 2.6-3.4 1.4-.6 3-.5 4.3.3 1.3.8 2 2.2 1.9 3.7 0 .6-.5 1-.5 1 0 .6.4 1 1 1s1-.4 1-1c0-.1.1-.2.1-.3.7-2.4-.1-5-2.1-6.6-1-.8-2.2-1.3-3.5-1.4 1.5-.5 3.2-.6 4.8-.1 2.1.7 3.7 2.5 4 4.8.3 2.4-.8 4.7-2.8 6-.5.3-.6 1-.3 1.5s1 .6 1.5.3c2.7-1.8 4.2-5 3.8-8.1z"/>
        </svg>
        使用微信登录
      </Button>

      {/* QQ 登录 */}
      <Button
        variant="outline"
        className="w-full h-12 text-base font-medium border-[#12B7F5] text-[#12B7F5] hover:bg-[#12B7F5]/10"
        onClick={() => handleOAuthSignIn('qq')}
      >
        <svg className="mr-2 h-5 w-5" viewBox="0 0 24 24" fill="currentColor">
          <path d="M12 2C6.5 2 2 6.5 2 12s4.5 10 10 10 10-4.5 10-10S17.5 2 12 2zm4.8 14.5c-.3.3-.7.5-1.1.6-.2.1-.4.1-.7.1h-5.8c-.2 0-.5 0-.7-.1-.4-.1-.8-.3-1.1-.6-.3-.3-.5-.7-.6-1.1-.1-.2-.1-.4-.1-.7V9.2c0-.2 0-.5.1-.7.1-.4.3-.8.6-1.1.3-.3.7-.5 1.1-.6.2-.1.5-.1.7-.1H15c.2 0 .5 0 .7.1.4.1.8.3 1.1.6.3.3.5.7.6 1.1.1.2.1.4.1.7v5.5c0 .2 0 .5-.1.7-.1.4-.3.8-.6 1.1z"/>
        </svg>
        使用 QQ 登录
      </Button>
    </div>
  );
}
