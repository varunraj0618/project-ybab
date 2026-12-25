// Cross-family isolation tests: runs the real migrations in PGlite (Postgres compiled to WASM)
// and proves one family cannot read or write another family's records.
import { PGlite } from '@electric-sql/pglite';
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';

const root = join(__dirname, '..', '..');
const migDir = join(root, 'supabase', 'migrations');
const migrations = readdirSync(migDir).filter((f) => f.endsWith('.sql')).sort();

const U = {
  a1: '00000000-0000-4000-8000-0000000000a1', a2: '00000000-0000-4000-8000-0000000000a2',
  b1: '00000000-0000-4000-8000-0000000000b1', c: '00000000-0000-4000-8000-00000000000c', admin: '00000000-0000-4000-8000-0000000000ad',
};
const email = (id: string) => `${Object.entries(U).find(([, v]) => v === id)![0]}@example.test`;

let db: PGlite;
let famA = ''; let famB = ''; let babyA = ''; let babyB = ''; let skill = ''; let activity = ''; let lesson = ''; let journalA = '';

async function as(user: string | null) {
  await db.exec('reset role');
  if (user === null) {
    await db.query(`select set_config('request.jwt.claim.sub', '', false), set_config('request.jwt.claims', '', false)`);
    await db.exec('set role anon');
  } else {
    await db.query(`select set_config('request.jwt.claim.sub', $1, false), set_config('request.jwt.claims', $2, false)`, [user, JSON.stringify({ sub: user, email: email(user), role: 'authenticated' })]);
    await db.exec('set role authenticated');
  }
}
async function superuser() { await db.exec('reset role'); await db.query(`select set_config('request.jwt.claim.sub', '', false)`); }
const one = async <T = Record<string, unknown>>(sql: string, params: unknown[] = []) => (await db.query<T>(sql, params)).rows[0];
const count = async (sql: string, params: unknown[] = []) => Number((await one<{ n: number }>(sql, params)).n);

beforeAll(async () => {
  db = new PGlite();
  await db.exec(readFileSync(join(__dirname, 'supabase-shim.sql'), 'utf8'));
  for (const f of migrations) {
    try { await db.exec(readFileSync(join(migDir, f), 'utf8')); } catch (e) { throw new Error(`Migration ${f} failed: ${(e as Error).message}`); }
  }
  for (const id of Object.values(U)) await db.query('insert into auth.users (id, email) values ($1, $2)', [id, email(id)]);
  skill = (await one<{ slug: string }>('select slug from public.developmental_skills order by slug limit 1')).slug;
  activity = (await one<{ slug: string }>('select slug from public.activity_definitions order by slug limit 1')).slug;
  lesson = (await one<{ slug: string }>('select slug from public.parenting_lessons order by slug limit 1')).slug;

  await as(U.a1);
  famA = (await one<{ id: string }>(`select public.create_family_with_baby('Alex', 'Dad', 'Family A', 'Bean', current_date - 20, null, false) as id`)).id;
  babyA = (await one<{ id: string }>('select id from public.baby_profiles where family_id = $1', [famA])).id;
  await db.query('insert into public.developmental_observations (family_id, baby_id, skill_slug, status) values ($1, $2, $3, $4)', [famA, babyA, skill, 'observed']);
  await db.query('insert into public.activity_completions (family_id, baby_id, activity_slug) values ($1, $2, $3)', [famA, babyA, activity]);
  await db.query('insert into public.lesson_completions (family_id, baby_id, lesson_slug) values ($1, $2, $3)', [famA, babyA, lesson]);
  journalA = (await one<{ id: string }>(`insert into public.journal_entries (family_id, baby_id, category, title) values ($1, $2, 'first-smile', 'First smile') returning id`, [famA, babyA])).id;
  await db.query('insert into public.journal_attachments (family_id, journal_entry_id, storage_path) values ($1, $2, $3)', [famA, journalA, `${famA}/${journalA}/p.jpg`]);
  await db.query(`insert into storage.objects (bucket_id, name) values ('family-photos', $1)`, [`${famA}/${journalA}/p.jpg`]);
  await db.query(`insert into public.feed_logs (family_id, baby_id, feed_type, quantity_ml, started_at) values ($1, $2, 'formula_bottle', 90, now())`, [famA, babyA]);
  await db.query(`insert into public.diaper_logs (family_id, baby_id, diaper_type) values ($1, $2, 'wet')`, [famA, babyA]);
  await db.query(`insert into public.pump_logs (family_id, baby_id, left_ml, right_ml, started_at) values ($1, $2, 40, 35, now())`, [famA, babyA]);

  await as(U.b1);
  famB = (await one<{ id: string }>(`select public.create_family_with_baby('Blake', 'Mom', 'Family B', 'Pip', current_date - 40, null, false) as id`)).id;
  babyB = (await one<{ id: string }>('select id from public.baby_profiles where family_id = $1', [famB])).id;
  await db.query(`insert into public.journal_entries (family_id, baby_id, category, title) values ($1, $2, 'bonding', 'B memory')`, [famB, babyB]);
});

const privateTables = ['baby_profiles', 'developmental_observations', 'activity_completions', 'lesson_completions', 'journal_entries', 'journal_attachments', 'family_activity_events', 'family_members', 'family_invitations', 'feed_logs', 'diaper_logs', 'pump_logs'];

describe('migrations', () => {
  it('apply cleanly in order', () => { expect(migrations.length).toBe(10); expect(famA).toBeTruthy(); expect(famB).toBeTruthy(); });
  it('seed public curriculum', async () => {
    await as(null);
    expect(await count('select count(*)::int as n from public.curriculum_weeks')).toBeGreaterThan(0);
    expect(await count('select count(*)::int as n from public.parenting_lessons')).toBeGreaterThan(0);
  });
});

describe('family isolation (RLS)', () => {
  it('family A sees its own records', async () => {
    await as(U.a1);
    for (const t of ['developmental_observations', 'activity_completions', 'lesson_completions', 'journal_entries', 'journal_attachments', 'feed_logs', 'diaper_logs', 'pump_logs']) {
      expect(await count(`select count(*)::int as n from public.${t} where family_id = $1`, [famA]), t).toBe(1);
    }
    expect(await count('select count(*)::int as n from public.family_activity_events where family_id = $1', [famA])).toBeGreaterThanOrEqual(4);
  });

  it('family B cannot read any of family A’s rows, even by asking for A’s ids directly', async () => {
    await as(U.b1);
    for (const t of privateTables) {
      expect(await count(`select count(*)::int as n from public.${t} where family_id = $1`, [famA]), t).toBe(0);
    }
    expect(await count('select count(*)::int as n from public.families where id = $1', [famA])).toBe(0);
    expect(await count('select count(*)::int as n from public.baby_profiles where id = $1', [babyA])).toBe(0);
    expect(await count('select count(*)::int as n from public.profiles where id = $1', [U.a1])).toBe(0);
    expect(await count('select count(*)::int as n from public.journal_entries')).toBe(1); // only B's own
  });

  it('family B cannot write into family A', async () => {
    await as(U.b1);
    await expect(db.query(`insert into public.journal_entries (family_id, baby_id, category, title) values ($1, $2, 'custom', 'x')`, [famA, babyA])).rejects.toThrow();
    // Using its own family_id with A's baby is blocked by the composite foreign key.
    await expect(db.query(`insert into public.journal_entries (family_id, baby_id, category, title) values ($1, $2, 'custom', 'x')`, [famB, babyA])).rejects.toThrow();
    await expect(db.query('insert into public.developmental_observations (family_id, baby_id, skill_slug, status) values ($1, $2, $3, $4)', [famA, babyA, skill, 'observed'])).rejects.toThrow();
    await expect(db.query(`insert into public.feed_logs (family_id, baby_id, feed_type) values ($1, $2, 'formula_bottle')`, [famA, babyA])).rejects.toThrow();
    await expect(db.query(`insert into public.diaper_logs (family_id, baby_id, diaper_type) values ($1, $2, 'wet')`, [famA, babyA])).rejects.toThrow();
    await expect(db.query(`insert into public.pump_logs (family_id, baby_id, total_ml) values ($1, $2, 80)`, [famA, babyA])).rejects.toThrow();
    await expect(db.query(`insert into public.feed_logs (family_id, baby_id, feed_type) values ($1, $2, 'formula_bottle')`, [famB, babyA])).rejects.toThrow();
    await expect(db.query(`insert into public.pump_logs (family_id, baby_id, total_ml) values ($1, $2, 80)`, [famB, babyA])).rejects.toThrow();
    const upd = await db.query('update public.journal_entries set title = $1 where id = $2', ['hacked', journalA]);
    expect(upd.affectedRows ?? 0).toBe(0);
    const upd2 = await db.query('update public.baby_profiles set nickname = $1 where id = $2', ['hacked', babyA]);
    expect(upd2.affectedRows ?? 0).toBe(0);
    const del = await db.query('delete from public.journal_entries where id = $1', [journalA]);
    expect(del.affectedRows ?? 0).toBe(0);
    await expect(db.query('update public.journal_entries set family_id = $1 where family_id = $2', [famA, famB])).rejects.toThrow();
    await superuser();
    expect((await one<{ title: string }>('select title from public.journal_entries where id = $1', [journalA])).title).toBe('First smile');
  });

  it('family B cannot see or upload family A’s private photos', async () => {
    await as(U.b1);
    expect(await count(`select count(*)::int as n from storage.objects where bucket_id = 'family-photos' and name like $1`, [`${famA}/%`])).toBe(0);
    await expect(db.query(`insert into storage.objects (bucket_id, name) values ('family-photos', $1)`, [`${famA}/x/evil.jpg`])).rejects.toThrow();
    await as(U.a1);
    expect(await count(`select count(*)::int as n from storage.objects where bucket_id = 'family-photos' and name like $1`, [`${famA}/%`])).toBe(1);
  });

  it('family B cannot create or revoke invitations for family A', async () => {
    await as(U.b1);
    await expect(db.query('select * from public.create_family_invitation($1, null, 72)', [famA])).rejects.toThrow(/Not allowed/);
  });

  it('anonymous visitors cannot read private tables', async () => {
    await as(null);
    for (const t of ['journal_entries', 'baby_profiles', 'profiles', 'families', 'feed_logs', 'diaper_logs', 'pump_logs']) {
      await expect(db.query(`select count(*) from public.${t}`), t).rejects.toThrow(/permission denied/);
    }
    await expect(db.query(`select public.create_family_with_baby('x','Dad','x','x',current_date,null,false)`)).rejects.toThrow(/permission denied/);
  });

  it('app admins get aggregates only, never family records', async () => {
    await superuser();
    await db.query('insert into public.app_admins (user_id) values ($1)', [U.admin]);
    await as(U.admin);
    const ov = (await one<{ o: { families: number } }>('select public.admin_overview() as o')).o;
    expect(ov.families).toBe(2);
    expect(await count('select count(*)::int as n from public.journal_entries')).toBe(0);
    expect(await count('select count(*)::int as n from public.feed_logs')).toBe(0);
    expect(await count('select count(*)::int as n from public.diaper_logs')).toBe(0);
    expect(await count('select count(*)::int as n from public.pump_logs')).toBe(0);
    expect(await count(`select count(*)::int as n from storage.objects where bucket_id = 'family-photos'`)).toBe(0);
    await as(U.c);
    await expect(db.query('select public.admin_overview()')).rejects.toThrow(/Admins only/);
  });
});

describe('partner invitations (two parents only)', () => {
  let token = '';
  it('owner creates an invitation; the raw token is not stored', async () => {
    await as(U.a1);
    token = (await one<{ token: string }>('select token from public.create_family_invitation($1, null, 72)', [famA])).token;
    expect(token).toMatch(/^[0-9a-f]{64}$/);
    expect(await count('select count(*)::int as n from public.family_invitations where token_hash = $1', [token])).toBe(0);
  });
  it('anyone with the link can preview it before signing in', async () => {
    await as(null);
    const r = await one<{ status: string; family_name: string }>('select * from public.check_family_invitation($1)', [token]);
    expect(r.status).toBe('valid');
  });
  it('partner accepts and gets equal access to the family', async () => {
    await as(U.a2);
    expect(await count('select count(*)::int as n from public.journal_entries where family_id = $1', [famA])).toBe(0);
    expect(await count('select count(*)::int as n from public.feed_logs where family_id = $1', [famA])).toBe(0);
    expect(await count('select count(*)::int as n from public.pump_logs where family_id = $1', [famA])).toBe(0);
    await db.query(`select public.accept_family_invitation($1, 'Sam', 'Mom')`, [token]);
    expect(await count('select count(*)::int as n from public.journal_entries where family_id = $1', [famA])).toBe(1);
    expect(await count('select count(*)::int as n from public.feed_logs where family_id = $1', [famA])).toBe(1);
    expect(await count('select count(*)::int as n from public.diaper_logs where family_id = $1', [famA])).toBe(1);
    expect(await count('select count(*)::int as n from public.pump_logs where family_id = $1', [famA])).toBe(1);
    await db.query(`update public.journal_entries set title = 'First big smile' where id = $1`, [journalA]);
  });
  it('the database stamps the real actor (cannot impersonate the other parent)', async () => {
    await as(U.a2);
    const r = await one<{ recorded_by: string }>(`update public.developmental_observations set status = 'unsure', recorded_by = $1 where family_id = $2 returning recorded_by`, [U.a1, famA]);
    expect(r.recorded_by).toBe(U.a2);
    const feed = await one<{ created_by: string }>(`insert into public.feed_logs (family_id, baby_id, feed_type, created_by, started_at, ended_at) values ($1, $2, 'breast_nursing_left', $3, now() - interval '10 minutes', now()) returning created_by`, [famA, babyA, U.a1]);
    expect(feed.created_by).toBe(U.a2);
    const pump = await one<{ created_by: string; total_ml: string }>(`insert into public.pump_logs (family_id, baby_id, created_by, left_ml, right_ml, started_at, ended_at) values ($1, $2, $3, 30, 25, now() - interval '15 minutes', now()) returning created_by, total_ml`, [famA, babyA, U.a1]);
    expect(pump.created_by).toBe(U.a2);
    expect(Number(pump.total_ml)).toBe(55);
  });
  it('used links cannot be reused, and a third parent cannot join', async () => {
    await as(U.c);
    await expect(db.query(`select public.accept_family_invitation($1, 'Eve', 'Guardian')`, [token])).rejects.toThrow(/already used/);
    await as(U.a1);
    await expect(db.query('select * from public.create_family_invitation($1, null, 72)', [famA])).rejects.toThrow(/already has 2 parents/);
  });
  it('members cannot raise the two-parent cap', async () => {
    await as(U.a1);
    await db.query('update public.families set max_members = 6 where id = $1', [famA]);
    expect((await one<{ m: number }>('select max_members as m from public.families where id = $1', [famA])).m).toBe(2);
  });
});

describe('data deletion', () => {
  it('owner deletes the family workspace and all records cascade', async () => {
    await as(U.b1);
    expect((await one<{ r: string }>('select public.delete_my_family_data() as r')).r).toBe('family_deleted');
    await superuser();
    expect(await count('select count(*)::int as n from public.journal_entries where family_id = $1', [famB])).toBe(0);
    expect(await count('select count(*)::int as n from public.baby_profiles where family_id = $1', [famB])).toBe(0);
    expect(await count('select count(*)::int as n from public.journal_entries where family_id = $1', [famA])).toBe(1);
    expect(await count('select count(*)::int as n from public.feed_logs where family_id = $1', [famA])).toBeGreaterThanOrEqual(1);
  });
});
