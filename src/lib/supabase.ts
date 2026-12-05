import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { env } from './env';

let client: SupabaseClient | null = null;

/** Browser Supabase client using ONLY the public URL + anon/publishable key. RLS protects all data. */
export function getSupabase(): SupabaseClient {
  if (!env.cloudConfigured) throw new Error('Supabase is not configured');
  if (!client) {
    client = createClient(env.supabaseUrl, env.supabaseAnonKey, {
      auth: {
        flowType: 'pkce', // magic links return ?code=… before the #hash, so HashRouter routes are untouched
        persistSession: true,
        autoRefreshToken: true,
        detectSessionInUrl: true,
        storageKey: 'ybab.auth',
      },
      realtime: { params: { eventsPerSecond: 5 } },
    });
  }
  return client;
}
