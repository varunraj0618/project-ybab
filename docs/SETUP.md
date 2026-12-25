# Setup

## 1. Supabase project
Project: `project-ybab` (ref `ubyikxxofaydkstwmcrf`, region us-west-1, free tier).

Apply the migrations **in order** (SQL editor, `supabase db push`, or the Supabase MCP `apply_migration`):

1. `20261204000100_helpers.sql`
2. `20261204000200_core_schema.sql`
3. `20261204000300_rls_policies.sql`
4. `20261204000400_functions_and_triggers.sql`
5. `20261204000500_storage.sql` (private buckets `family-photos`, `beta-screenshots`)
6. `20261204000600_realtime.sql`
7. `20261204000700_seed_curriculum.sql` (public curriculum only; regenerate with `npm run seed:sql`)
8. `20261204000800_advisor_fixes.sql` (indexes + redundant policy cleanup from Supabase advisors)
9. `20261219000900_feed_diaper_tracker.sql` (feeds & diapers tables, family RLS, realtime)
10. `20261219001000_pump_logs.sql` (pump sessions with left/right/total mL, family RLS, realtime)

Status: migrations 1–8 are applied to `ubyikxxofaydkstwmcrf` and `delete-account` is deployed (Dec 4, 2026). Apply migrations 9 and 10 before using the Tracker tab or the iOS app against the live project. Migration 10 is required for pump logging.

Deploy the Edge Function: `supabase functions deploy delete-account` (JWT verification on).

## 2. Auth URLs (Dashboard → Authentication → URL Configuration)
- **Site URL:** `https://varunraj0618.github.io/project-ybab/`
- **Redirect URLs:** `https://varunraj0618.github.io/project-ybab/**` and `http://localhost:5173/**`

Email provider: enabled. The web and iOS apps support **email + password** (recommended for dedicated logins and the native iPhone app) and **magic links**. In Authentication → Providers → Email, keep Email enabled. Password sign-in does not need a custom URL scheme. If “Confirm email” is on, new password accounts must confirm once, then they can sign in with the password on web or iOS.

Free-tier Supabase email is rate-limited (a few emails per hour) — for more than a handful of testers add custom SMTP (Authentication → Emails → SMTP).

## 3. Frontend env
Copy `.env.example` to `.env.local` and set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` (publishable/anon key — **never** the service-role key).

## 4. First admin and beta list
After you sign in once, run in the SQL editor:
```sql
insert into public.app_admins (user_id) select id from auth.users where email = 'you@example.com';
```
While `beta_access` is empty, any signed-in email can create a family. Approving the first email in the Admin portal makes new-family creation invitation-only. Co-parents always join through an invitation link, which works regardless of the beta list.
