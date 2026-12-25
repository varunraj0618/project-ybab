import { getSupabase } from '../../lib/supabase';
import { appRootUrl, env } from '../../lib/env';

export function isValidEmail(email: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim());
}

/** Send a passwordless magic link. The session is established when the parent opens the email. */
export async function sendMagicLink(email: string, nextHash = '/'): Promise<void> {
  if (!env.cloudConfigured) throw new Error('Cloud accounts aren’t configured on this build yet. You can still explore the demo.');
  const redirectTo = `${appRootUrl()}#${nextHash.startsWith('/') ? nextHash : `/${nextHash}`}`;
  const { error } = await getSupabase().auth.signInWithOtp({
    email: email.trim(),
    options: { emailRedirectTo: redirectTo, shouldCreateUser: true },
  });
  if (error) throw error;
}
