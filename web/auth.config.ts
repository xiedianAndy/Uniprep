/**
 * Auth.js 配置文件
 * 支持 Apple, Google, Facebook, WeChat, QQ, Email, Phone
 */

import type { NextAuthConfig } from 'next-auth';
import AppleProvider from 'next-auth/providers/apple';
import GoogleProvider from 'next-auth/providers/google';
import FacebookProvider from 'next-auth/providers/facebook';
import CredentialsProvider from 'next-auth/providers/credentials';
import { WeChatProvider, QQProvider } from '@/lib/auth-providers';

export default {
  providers: [
    // Apple 登录
    AppleProvider({
      clientId: process.env.APPLE_CLIENT_ID!,
      clientSecret: process.env.APPLE_CLIENT_SECRET!,
    }),
    
    // Google 登录
    GoogleProvider({
      clientId: process.env.GOOGLE_CLIENT_ID!,
      clientSecret: process.env.GOOGLE_CLIENT_SECRET!,
      authorization: {
        params: {
          prompt: 'consent',
          access_type: 'offline',
          response_type: 'code',
        },
      },
    }),
    
    // Facebook 登录
    FacebookProvider({
      clientId: process.env.FACEBOOK_CLIENT_ID!,
      clientSecret: process.env.FACEBOOK_CLIENT_SECRET!,
    }),
    
    // 微信登录（自定义 Provider）
    WeChatProvider({
      clientId: process.env.WECHAT_APP_ID!,
      clientSecret: process.env.WECHAT_APP_SECRET!,
    }),
    
    // QQ 登录（自定义 Provider）
    QQProvider({
      clientId: process.env.QQ_APP_ID!,
      clientSecret: process.env.QQ_APP_KEY!,
    }),
    
    // 邮箱/手机号密码登录
    CredentialsProvider({
      id: 'credentials',
      name: 'Email or Phone',
      credentials: {
        identifier: { label: 'Email or Phone', type: 'text' },
        password: { label: 'Password', type: 'password' },
      },
      async authorize(credentials) {
        // 这里会在 auth.ts 中实现具体逻辑
        return null;
      },
    }),
    
    // 验证码登录（手机号）
    CredentialsProvider({
      id: 'phone-code',
      name: 'Phone Code',
      credentials: {
        phone: { label: 'Phone', type: 'text' },
        code: { label: 'Verification Code', type: 'text' },
      },
      async authorize(credentials) {
        // 这里会在 auth.ts 中实现具体逻辑
        return null;
      },
    }),
  ],
  
  pages: {
    signIn: '/auth/signin',
    error: '/auth/error',
  },
  
  callbacks: {
    async jwt({ token, user, account, profile }) {
      // 首次登录时，将用户信息添加到 token
      if (user) {
        token.id = user.id;
      }
      
      // OAuth 登录时，保存 provider 信息
      if (account) {
        token.provider = account.provider;
        token.providerAccountId = account.providerAccountId;
      }
      
      return token;
    },
    
    async session({ session, token }) {
      // 将 token 信息传递到 session
      if (token && session.user) {
        session.user.id = token.id as string;
        (session as any).provider = token.provider;
      }
      
      return session;
    },
  },
  
  session: {
    strategy: 'jwt',
    maxAge: 30 * 24 * 60 * 60, // 30 天
  },
  
  secret: process.env.NEXTAUTH_SECRET,
} satisfies NextAuthConfig;
