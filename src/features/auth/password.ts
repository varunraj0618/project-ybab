import { getSupabase } from '../../lib/supabase';
import { appRootUrl, env } from '../../lib/env';

export function isValidPassword(password: string): boolean {
  return password.length >= 8;
}

function requireCloud() {
  if (!env.cloudConfigured) throw new Error('Cloud accounts aren’t configured on this build yet. You can still explore the demo.');
}

/** Dedicated email + password sign-in. Works on web and native iOS without a custom URL scheme. */
export async function signInWithPassword(email: string, password: string): Promise<void> {
  requireCloud();
  const { error } = await getSupabase().auth.signInWithPassword({ email: email.trim(), password });
  if (error) throw error;
}

/**
 * Create an account with email + password.
 * If the project requires email confirmation, `needsConfirmation` is true and the parent must open the email once.
 */
export async function signUpWithPassword(email: string, password: string): Promise<{ needsConfirmation: boolean }> {
  requireCloud();
  const { data, error } = await getSupabase().auth.signUp({
    email: email.trim(),
    password,
    options: { emailRedirectTo: appRootUrl() },
  });
  if (error) throw error;
  return { needsConfirmation: !data.session };
}

export async function sendPasswordReset(email: string): Promise<void> {
  requireCloud();
  const { error } = await getSupabase().auth.resetPasswordForEmail(email.trim(), { redirectTo: `${appRootUrl()}#/auth/signin` });
  if (error) throw error;
}
