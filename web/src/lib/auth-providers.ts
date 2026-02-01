/**
 * 自定义 OAuth Providers (微信、QQ)
 * Auth.js v5 使用标准 OAuth 协议
 */

import type { OAuthConfig, OAuthUserConfig } from 'next-auth/providers';

/**
 * 微信 OAuth Provider
 * 使用微信开放平台 OAuth 2.0
 */
export function WeChatProvider<P>(
  options: OAuthUserConfig<P>
): OAuthConfig<P> {
  return {
    id: 'wechat',
    name: 'WeChat',
    type: 'oauth',
    
    authorization: {
      url: 'https://open.weixin.qq.com/connect/qrconnect',
      params: {
        appid: options.clientId,
        response_type: 'code',
        scope: 'snsapi_login',
      },
    },
    
    token: {
      url: 'https://api.weixin.qq.com/sns/oauth2/access_token',
      async request({ params, provider }) {
        const url = new URL(provider.token!.url!);
        url.searchParams.append('appid', provider.clientId!);
        url.searchParams.append('secret', provider.clientSecret!);
        url.searchParams.append('code', params.code!);
        url.searchParams.append('grant_type', 'authorization_code');

        const response = await fetch(url.toString());
        const tokens = await response.json();
        
        return { tokens };
      },
    },
    
    userinfo: {
      url: 'https://api.weixin.qq.com/sns/userinfo',
      async request({ tokens, provider }) {
        const url = new URL(provider.userinfo!.url!);
        url.searchParams.append('access_token', tokens.access_token!);
        url.searchParams.append('openid', tokens.openid);
        
        const response = await fetch(url.toString());
        const profile = await response.json();
        
        return profile;
      },
    },
    
    profile(profile: any) {
      return {
        id: profile.openid,
        name: profile.nickname,
        email: null, // 微信不提供邮箱
        image: profile.headimgurl,
      };
    },
    
    style: {
      logo: '/icons/wechat.svg',
      logoDark: '/icons/wechat.svg',
      bg: '#07C160',
      text: '#fff',
      bgDark: '#07C160',
      textDark: '#fff',
    },
    
    options,
  };
}

/**
 * QQ OAuth Provider
 * 使用 QQ 互联 OAuth 2.0
 */
export function QQProvider<P>(
  options: OAuthUserConfig<P>
): OAuthConfig<P> {
  return {
    id: 'qq',
    name: 'QQ',
    type: 'oauth',
    
    authorization: {
      url: 'https://graph.qq.com/oauth2.0/authorize',
      params: {
        response_type: 'code',
        scope: 'get_user_info',
      },
    },
    
    token: {
      url: 'https://graph.qq.com/oauth2.0/token',
      async request({ params, provider }) {
        const url = new URL(provider.token!.url!);
        url.searchParams.append('client_id', provider.clientId!);
        url.searchParams.append('client_secret', provider.clientSecret!);
        url.searchParams.append('code', params.code!);
        url.searchParams.append('grant_type', 'authorization_code');
        url.searchParams.append('fmt', 'json');

        const response = await fetch(url.toString());
        const tokens = await response.json();
        
        return { tokens };
      },
    },
    
    userinfo: {
      async request({ tokens }) {
        // 第一步：获取 OpenID
        const openIdUrl = new URL('https://graph.qq.com/oauth2.0/me');
        openIdUrl.searchParams.append('access_token', tokens.access_token!);
        openIdUrl.searchParams.append('fmt', 'json');
        
        const openIdResponse = await fetch(openIdUrl.toString());
        const { openid, client_id } = await openIdResponse.json();
        
        // 第二步：获取用户信息
        const userInfoUrl = new URL('https://graph.qq.com/user/get_user_info');
        userInfoUrl.searchParams.append('access_token', tokens.access_token!);
        userInfoUrl.searchParams.append('oauth_consumer_key', client_id);
        userInfoUrl.searchParams.append('openid', openid);
        
        const userInfoResponse = await fetch(userInfoUrl.toString());
        const profile = await userInfoResponse.json();
        
        return { ...profile, openid };
      },
    },
    
    profile(profile: any) {
      return {
        id: profile.openid,
        name: profile.nickname,
        email: null, // QQ 不提供邮箱
        image: profile.figureurl_qq_2 || profile.figureurl_qq_1,
      };
    },
    
    style: {
      logo: '/icons/qq.svg',
      logoDark: '/icons/qq.svg',
      bg: '#12B7F5',
      text: '#fff',
      bgDark: '#12B7F5',
      textDark: '#fff',
    },
    
    options,
  };
}
