// Public, build-time configuration only. Never place service-role or private keys in VITE_ variables.
const url = (import.meta.env.VITE_SUPABASE_URL as string | undefined)?.trim() ?? '';
const anonKey = (import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined)?.trim() ?? '';

export const APP_NAME = 'Project YBAB';
export const APP_VERSION = '5.0';
export const APP_EDITION = 'Family Cloud Edition';
export const APP_TAGLINE = 'Little moments. Big beginnings.';

function looksConfigured(u: string, k: string) {
  return /^https:\/\/.+/.test(u) && !u.includes('YOUR-PROJECT-REF') && k.length > 20 && !k.startsWith('your-');
}

export const env = {
  supabaseUrl: url,
  supabaseAnonKey: anonKey,
  cloudConfigured: looksConfigured(url, anonKey),
  base: import.meta.env.BASE_URL,
  siteUrl: ((import.meta.env.VITE_SITE_URL as string | undefined) || '').trim(),
};

/** Absolute URL of the app root (used for magic-link and invitation redirects). */
export function appRootUrl(): string {
  if (env.siteUrl) return env.siteUrl.endsWith('/') ? env.siteUrl : `${env.siteUrl}/`;
  if (typeof window === 'undefined') return env.base;
  return `${window.location.origin}${env.base}`;
}
