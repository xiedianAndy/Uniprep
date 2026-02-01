/**
 * 发送验证码 API
 * 支持手机号和邮箱
 */

import { NextRequest, NextResponse } from 'next/server';
import { supabaseAdmin } from '@/lib/supabase';
import type { VerificationCodeType } from '@/types/database';

// 生成 6 位随机验证码
function generateCode(): string {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

// 发送短信（需要接入阿里云/腾讯云短信服务）
async function sendSMS(phone: string, code: string): Promise<boolean> {
  // TODO: 接入实际的短信服务
  // 示例：使用阿里云短信服务
  
  console.log(`发送短信验证码到 ${phone}: ${code}`);
  
  // 临时模拟：开发环境直接返回成功
  if (process.env.NODE_ENV === 'development') {
    return true;
  }
  
  // 生产环境需要实现实际的短信发送逻辑
  try {
    // const response = await fetch('https://dysmsapi.aliyuncs.com/', {
    //   method: 'POST',
    //   headers: {
    //     'Content-Type': 'application/json',
    //   },
    //   body: JSON.stringify({
    //     PhoneNumbers: phone,
    //     SignName: process.env.SMS_SIGN_NAME,
    //     TemplateCode: process.env.SMS_TEMPLATE_CODE,
    //     TemplateParam: JSON.stringify({ code }),
    //   }),
    // });
    
    return true;
  } catch (error) {
    console.error('短信发送失败:', error);
    return false;
  }
}

// 发送邮件（可以使用 Resend/SendGrid）
async function sendEmail(email: string, code: string): Promise<boolean> {
  // TODO: 接入实际的邮件服务
  
  console.log(`发送邮件验证码到 ${email}: ${code}`);
  
  // 开发环境直接返回成功
  if (process.env.NODE_ENV === 'development') {
    return true;
  }
  
  return true;
}

export async function POST(request: NextRequest) {
  try {
    const { contact, type } = await request.json();
    
    if (!contact || !type) {
      return NextResponse.json(
        { success: false, message: '参数缺失' },
        { status: 400 }
      );
    }
    
    // 验证类型
    const validTypes: VerificationCodeType[] = [
      'phone_login',
      'email_login',
      'phone_verify',
      'email_verify',
    ];
    
    if (!validTypes.includes(type)) {
      return NextResponse.json(
        { success: false, message: '验证码类型无效' },
        { status: 400 }
      );
    }
    
    // 判断是手机号还是邮箱
    const isPhone = /^1[3-9]\d{9}$/.test(contact);
    const isEmail = /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(contact);
    
    if (!isPhone && !isEmail) {
      return NextResponse.json(
        { success: false, message: '手机号或邮箱格式无效' },
        { status: 400 }
      );
    }
    
    // 检查发送频率（1 分钟内只能发送一次）
    const oneMinuteAgo = new Date(Date.now() - 60 * 1000).toISOString();
    
    const { data: recentCode } = await supabaseAdmin
      .from('verification_codes')
      .select('id')
      .eq('contact', contact)
      .eq('code_type', type)
      .gt('created_at', oneMinuteAgo)
      .limit(1)
      .single();
    
    if (recentCode) {
      return NextResponse.json(
        { success: false, message: '请勿频繁发送验证码，请 1 分钟后重试' },
        { status: 429 }
      );
    }
    
    // 生成验证码
    const code = generateCode();
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000); // 10 分钟后过期
    
    // 保存到数据库
    const { error } = await supabaseAdmin
      .from('verification_codes')
      .insert({
        contact,
        code,
        code_type: type,
        expires_at: expiresAt.toISOString(),
      });
    
    if (error) {
      console.error('保存验证码失败:', error);
      return NextResponse.json(
        { success: false, message: '服务器错误' },
        { status: 500 }
      );
    }
    
    // 发送验证码
    let sent = false;
    
    if (isPhone) {
      sent = await sendSMS(contact, code);
    } else {
      sent = await sendEmail(contact, code);
    }
    
    if (!sent) {
      return NextResponse.json(
        { success: false, message: '验证码发送失败，请稍后重试' },
        { status: 500 }
      );
    }
    
    return NextResponse.json({
      success: true,
      message: '验证码已发送',
      expiresIn: 600, // 10 分钟，单位：秒
    });
  } catch (error) {
    console.error('发送验证码错误:', error);
    return NextResponse.json(
      { success: false, message: '服务器错误' },
      { status: 500 }
    );
  }
}
