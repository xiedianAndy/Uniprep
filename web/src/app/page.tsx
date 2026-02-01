/**
 * 首页 - 重定向到登录页
 */

import { redirect } from 'next/navigation';
import { auth } from '@/../../auth';

export default async function HomePage() {
  const session = await auth();
  
  if (!session) {
    redirect('/auth/signin');
  }
  
  redirect('/dashboard');
}
