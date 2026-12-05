// Supabase Edge Function: delete-account
// Deletes the calling user's family data (owner: whole family; co-parent: leaves) and then their auth user.
// The service-role key is read from the Edge runtime environment (never shipped to the browser).
import { createClient } from 'npm:@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  const url = Deno.env.get('SUPABASE_URL');
  const anon = Deno.env.get('SUPABASE_ANON_KEY');
  const service = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const authHeader = req.headers.get('Authorization') ?? '';
  if (!url || !anon || !service) return json({ error: 'Server not configured' }, 500);
  if (!authHeader.startsWith('Bearer ')) return json({ error: 'Not signed in' }, 401);

  // Act as the caller (RLS + auth.uid() apply) to verify identity and remove family data.
  const asUser = createClient(url, anon, { global: { headers: { Authorization: authHeader } }, auth: { persistSession: false } });
  const { data: userData, error: userErr } = await asUser.auth.getUser(authHeader.slice(7));
  if (userErr || !userData.user) return json({ error: 'Not signed in' }, 401);
  const uid = userData.user.id;

  const admin = createClient(url, service, { auth: { persistSession: false, autoRefreshToken: false } });

  // If the caller owns a family, remove its private photos first (Storage is not cascaded by Postgres).
  const { data: membership } = await admin.from('family_members').select('family_id, member_role').eq('user_id', uid).maybeSingle();
  if (membership?.member_role === 'owner') {
    const prefix = membership.family_id as string;
    const { data: top } = await admin.storage.from('family-photos').list(prefix, { limit: 1000 });
    for (const folder of top ?? []) {
      const { data: files } = await admin.storage.from('family-photos').list(`${prefix}/${folder.name}`, { limit: 1000 });
      const paths = (files ?? []).map((f) => `${prefix}/${folder.name}/${f.name}`);
      if (paths.length) await admin.storage.from('family-photos').remove(paths);
    }
  }

  const { error: rpcErr } = await asUser.rpc('delete_my_family_data');
  if (rpcErr) return json({ error: rpcErr.message }, 400);

  const { error: delErr } = await admin.auth.admin.deleteUser(uid);
  if (delErr) return json({ error: delErr.message }, 500);
  return json({ ok: true });
});
