# Security & privacy model

- **Family isolation in the database.** Every private table carries `family_id`; RLS policies allow access only when `is_family_member(family_id)` is true for `auth.uid()`. Child records use composite foreign keys `(baby_id, family_id)` so a row can never point at another family's baby. Tests in `tests/sql/rls.test.ts` run the real migrations in PGlite and prove a second family cannot read, insert, update or delete the first family's rows, photos, feeds, pumps or diapers, even with the first family's ids.
- **Two parents only.** `families.max_members = 2`, protected by a trigger so members can't raise it; invitations are rejected once two parents exist.
- **Invitations** are random 64-hex tokens; only `sha256(token)` is stored. Single use, 72-hour expiry, optional email lock, revocable. Accepting runs in a `SECURITY DEFINER` function with explicit checks.
- **Actor stamping.** Triggers set `recorded_by` / `completed_by` / `author_id` from `auth.uid()` so a parent cannot impersonate the other.
- **Photos** live in the private `family-photos` bucket under `<family_id>/…`; storage policies require family membership; the app shows them via 10-minute signed URLs.
- **Admins** see aggregate counts and voluntarily submitted feedback via `admin_overview()` — no policy grants them family rows, journals or photos.
- **Keys.** The browser only gets the Supabase URL and publishable/anon key. The service-role key exists only inside the `delete-account` Edge Function runtime. `npm run security:scan` fails the build if secrets, env files, source maps or service-role references appear in the repo or bundle.
- **Service worker** caches only same-origin static files; it never caches Supabase API, auth, realtime or signed photo URLs.
- **Deletion & export.** Owners can delete the whole workspace; co-parents can leave; anyone can delete their account (Edge Function removes the auth user). Export downloads a JSON file.
- **No tracking.** No analytics, ads or third-party scripts. No data is sent to AI services.

Report security issues privately to the repository owner.
