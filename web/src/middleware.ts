/**
 * Next.js Middleware
 * 用于保护受限路由
 */

import { auth } from '@/../../auth';
import { NextResponse } from 'next/server';

export default auth((req) => {
  const { nextUrl } = req;
  const isLoggedIn = !!req.auth;

  const isAuthPage = nextUrl.pathname.startsWith('/auth');
  const isApiRoute = nextUrl.pathname.startsWith('/api');
  const isPublicRoute = nextUrl.pathname === '/' || isAuthPage;

  // API 路由不做重定向处理
  if (isApiRoute) {
    return NextResponse.next();
  }

  // 已登录用户访问登录页，重定向到仪表盘
  if (isLoggedIn && isAuthPage) {
    return NextResponse.redirect(new URL('/dashboard', nextUrl));
  }

  // 未登录用户访问受保护页面，重定向到登录页
  if (!isLoggedIn && !isPublicRoute) {
    return NextResponse.redirect(new URL('/auth/signin', nextUrl));
  }

  return NextResponse.next();
});

export const config = {
  matcher: ['/((?!_next/static|_next/image|favicon.ico).*)'],
};
