/**
 * 手机号验证码登录表单
 */

'use client';

import { useState } from 'react';
import { signIn } from 'next-auth/react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { useToast } from '@/components/ui/use-toast';

export function PhoneLoginForm() {
  const [phone, setPhone] = useState('');
  const [code, setCode] = useState('');
  const [countdown, setCountdown] = useState(0);
  const [loading, setLoading] = useState(false);
  const { toast } = useToast();

  const handleSendCode = async () => {
    if (!phone) {
      toast({
        title: '错误',
        description: '请输入手机号',
        variant: 'destructive',
      });
      return;
    }

    if (!/^1[3-9]\d{9}$/.test(phone)) {
      toast({
        title: '错误',
        description: '手机号格式不正确',
        variant: 'destructive',
      });
      return;
    }

    try {
      setLoading(true);

      const response = await fetch('/api/auth/send-code', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contact: phone,
          type: 'phone_login',
        }),
      });

      const data = await response.json();

      if (data.success) {
        toast({
          title: '成功',
          description: '验证码已发送',
        });

        // 开始倒计时
        setCountdown(60);
        const timer = setInterval(() => {
          setCountdown((prev) => {
            if (prev <= 1) {
              clearInterval(timer);
              return 0;
            }
            return prev - 1;
          });
        }, 1000);
      } else {
        toast({
          title: '错误',
          description: data.message || '发送失败',
          variant: 'destructive',
        });
      }
    } catch (error) {
      toast({
        title: '错误',
        description: '网络错误，请稍后重试',
        variant: 'destructive',
      });
    } finally {
      setLoading(false);
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    if (!phone || !code) {
      toast({
        title: '错误',
        description: '请填写完整信息',
        variant: 'destructive',
      });
      return;
    }

    try {
      setLoading(true);

      const result = await signIn('phone-code', {
        phone,
        code,
        redirect: false,
      });

      if (result?.error) {
        toast({
          title: '登录失败',
          description: '验证码错误或已过期',
          variant: 'destructive',
        });
      } else {
        window.location.href = '/dashboard';
      }
    } catch (error) {
      toast({
        title: '错误',
        description: '登录失败，请稍后重试',
        variant: 'destructive',
      });
    } finally {
      setLoading(false);
    }
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      <div className="space-y-2">
        <Label htmlFor="phone">手机号</Label>
        <Input
          id="phone"
          type="tel"
          placeholder="请输入手机号"
          value={phone}
          onChange={(e) => setPhone(e.target.value)}
          maxLength={11}
        />
      </div>

      <div className="space-y-2">
        <Label htmlFor="code">验证码</Label>
        <div className="flex gap-2">
          <Input
            id="code"
            type="text"
            placeholder="请输入验证码"
            value={code}
            onChange={(e) => setCode(e.target.value)}
            maxLength={6}
          />
          <Button
            type="button"
            variant="outline"
            onClick={handleSendCode}
            disabled={countdown > 0 || loading}
            className="whitespace-nowrap"
          >
            {countdown > 0 ? `${countdown}秒` : '发送验证码'}
          </Button>
        </div>
      </div>

      <Button type="submit" className="w-full" disabled={loading}>
        {loading ? '登录中...' : '登录'}
      </Button>
    </form>
  );
}
