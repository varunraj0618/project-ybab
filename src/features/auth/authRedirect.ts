// Supabase magic links (PKCE) return to the site with ?code=… or ?error=…&error_description=… in the query string.
// We capture errors (e.g. expired/used links) before the app renders, then clean the URL.
const KEY = 'ybab.authError';

export function captureAuthRedirectError(loc: Location = window.location) {
  const params = new URLSearchParams(loc.search);
  const hashParams = new URLSearchParams(loc.hash.includes('error=') ? loc.hash.slice(loc.hash.indexOf('error=')) : '');
  const code = params.get('error_code') || hashParams.get('error_code');
  const desc = params.get('error_description') || hashParams.get('error_description');
  if (params.get('error') || hashParams.get('error')) {
    sessionStorage.setItem(KEY, describeAuthError(code, desc));
    window.history.replaceState(null, '', `${loc.pathname}#/welcome`);
  }
}

export function describeAuthError(code: string | null, desc: string | null): string {
  if (code === 'otp_expired' || /expired/i.test(desc ?? '')) return 'That sign-in link has expired or was already used. Request a new one below.';
  if (/access_denied/i.test(code ?? '')) return 'Sign-in was cancelled or denied. Please try again.';
  return desc ? `Sign-in problem: ${desc.replace(/\+/g, ' ')}` : 'Sign-in failed. Please request a new link.';
}

export function takeAuthError(): string | null {
  const v = sessionStorage.getItem(KEY);
  if (v) sessionStorage.removeItem(KEY);
  return v;
}

export const PENDING_INVITE_KEY = 'ybab.pendingInvite';
