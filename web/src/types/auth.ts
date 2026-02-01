/**
 * 认证相关类型定义
 */

import { AuthProviderType } from './database';

export interface LoginCredentials {
  email?: string;
  phone?: string;
  password?: string;
  verificationCode?: string;
}

export interface RegisterData {
  email?: string;
  phone?: string;
  password: string;
  nickname?: string;
}

export interface AuthResponse {
  success: boolean;
  message?: string;
  user?: {
    id: string;
    email?: string;
    phone?: string;
    nickname?: string;
    avatar_url?: string;
  };
  token?: string;
}

export interface OAuthProfile {
  id: string;
  email?: string;
  name?: string;
  avatar?: string;
  provider: AuthProviderType;
}

export interface LinkAccountRequest {
  userId: string;
  provider: AuthProviderType;
  providerAccountId: string;
  linkMethod: 'email' | 'phone';
  linkValue: string;
}
