-- 0004: privileged operations as SECURITY DEFINER functions, actor stamping and the family activity feed.

-- ───────────── Actor stamping: the database (not the client) decides who did what ─────────────
create or replace function public.stamp_actor()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  col text := tg_argv[0];
begin
  if auth.uid() is not null then
    new := jsonb_populate_record(new, jsonb_build_object(col, auth.uid()));
  end if;
  return new;
end $$;

create trigger t_obs_actor before insert or update on public.developmental_observations for each row execute function public.stamp_actor('recorded_by');
create trigger t_act_actor before insert on public.activity_completions for each row execute function public.stamp_actor('completed_by');
create trigger t_les_actor before insert on public.lesson_completions for each row execute function public.stamp_actor('completed_by');
create trigger t_jou_actor before insert on public.journal_entries for each row execute function public.stamp_actor('author_id');
create trigger t_att_actor before insert on public.journal_attachments for each row execute function public.stamp_actor('uploaded_by');

-- ───────────── Family activity feed ─────────────
create or replace function public.actor_name(p_user uuid)
returns text language sql stable security definer set search_path = public as $$
  select coalesce((select display_name from public.profiles where id = p_user), 'A parent');
$$;

create or replace function public.log_family_event()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_actor uuid := coalesce(auth.uid(), null);
  v_kind text;
  v_subject text;
  v_summary text;
begin
  if tg_table_name = 'activity_completions' then
    v_actor := coalesce(v_actor, new.completed_by); v_kind := 'activity_completed'; v_subject := new.activity_slug;
    v_summary := public.actor_name(v_actor) || ' completed ' || coalesce((select title from public.activity_definitions where slug = new.activity_slug), new.activity_slug);
  elsif tg_table_name = 'lesson_completions' then
    v_actor := coalesce(v_actor, new.completed_by); v_kind := 'lesson_completed'; v_subject := new.lesson_slug;
    v_summary := public.actor_name(v_actor) || ' completed the lesson “' || coalesce((select title from public.parenting_lessons where slug = new.lesson_slug), new.lesson_slug) || '”';
  elsif tg_table_name = 'developmental_observations' then
    if tg_op = 'UPDATE' and new.status is not distinct from old.status then return new; end if;
    v_actor := coalesce(v_actor, new.recorded_by); v_kind := 'observation_recorded'; v_subject := new.skill_slug;
    v_summary := public.actor_name(v_actor) || case new.status when 'observed' then ' observed ' when 'not_yet' then ' marked not yet: ' else ' is unsure about ' end
      || lower(coalesce((select name from public.developmental_skills where slug = new.skill_slug), new.skill_slug));
  elsif tg_table_name = 'journal_entries' then
    v_actor := coalesce(v_actor, new.author_id); v_kind := 'memory_added'; v_subject := new.id::text;
    v_summary := public.actor_name(v_actor) || ' added a memory: ' || new.title;
  elsif tg_table_name = 'family_members' then
    v_actor := new.user_id; v_kind := 'member_joined'; v_subject := new.user_id::text;
    v_summary := public.actor_name(new.user_id) || ' joined the family';
  else
    return new;
  end if;
  insert into public.family_activity_events (family_id, actor_id, kind, subject, summary) values (new.family_id, v_actor, v_kind, v_subject, v_summary);
  return new;
end $$;

create trigger t_act_event after insert on public.activity_completions for each row execute function public.log_family_event();
create trigger t_les_event after insert on public.lesson_completions for each row execute function public.log_family_event();
create trigger t_obs_event after insert or update on public.developmental_observations for each row execute function public.log_family_event();
create trigger t_jou_event after insert on public.journal_entries for each row execute function public.log_family_event();
create trigger t_mem_event after insert on public.family_members for each row execute function public.log_family_event();

-- ───────────── Beta access ─────────────
create or replace function public.has_beta_access()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.beta_access b
    where lower(b.email) = lower(coalesce(auth.jwt() ->> 'email', '')) and b.status = 'approved'
  );
$$;


-- Members may rename the family, but cannot raise the two-parent cap or reassign ownership.
create or replace function public.protect_family_columns()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.max_members := old.max_members;
  new.created_by := old.created_by;
  return new;
end $$;
create trigger t_protect_family before update on public.families
  for each row execute function public.protect_family_columns();

-- ───────────── Create family + baby (onboarding) ─────────────
create or replace function public.create_family_with_baby(
  p_display_name text, p_role text, p_family_name text, p_baby_nickname text,
  p_date_of_birth date, p_due_date date default null, p_use_corrected_age boolean default false
) returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_family uuid;
begin
  if v_uid is null then raise exception 'Not signed in' using errcode = '28000'; end if;
  -- Invitation-only once any beta_access rows exist; empty list allows the first family to form.
  if exists (select 1 from public.beta_access) and not public.has_beta_access() then
    raise exception 'This email is not on the private beta list yet' using errcode = '42501';
  end if;
  if exists (select 1 from public.family_members where user_id = v_uid) then raise exception 'You already belong to a family' using errcode = '23505'; end if;
  if p_date_of_birth > current_date + 1 then raise exception 'Date of birth cannot be in the future'; end if;

  insert into public.profiles (id, display_name, role) values (v_uid, trim(p_display_name), p_role)
    on conflict (id) do update set display_name = excluded.display_name, role = excluded.role;
  insert into public.families (name, created_by) values (trim(p_family_name), v_uid) returning id into v_family;
  insert into public.family_members (family_id, user_id, member_role) values (v_family, v_uid, 'owner');
  insert into public.baby_profiles (family_id, nickname, date_of_birth, due_date, use_corrected_age)
    values (v_family, trim(p_baby_nickname), p_date_of_birth, p_due_date, coalesce(p_use_corrected_age, false));
  return v_family;
end $$;

-- ───────────── Partner invitations (secure, expiring, single-use) ─────────────
create or replace function public.create_family_invitation(p_family_id uuid, p_email text default null, p_valid_hours int default 72)
returns table (token text, expires_at timestamptz) language plpgsql security definer set search_path = public as $$
declare
  v_token text := replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', '');
  v_expires timestamptz := now() + make_interval(hours => least(greatest(coalesce(p_valid_hours, 72), 1), 168));
  v_count int;
  v_max int;
begin
  if auth.uid() is null or not public.is_family_member(p_family_id) then raise exception 'Not allowed' using errcode = '42501'; end if;
  select count(*), f.max_members into v_count, v_max from public.family_members m join public.families f on f.id = m.family_id
    where m.family_id = p_family_id group by f.max_members;
  if v_count >= v_max then raise exception 'This family already has % parents', v_max using errcode = '23514'; end if;
  -- Only one open invitation at a time: revoke older unused ones.
  update public.family_invitations set revoked_at = now()
    where family_id = p_family_id and accepted_at is null and revoked_at is null;
  insert into public.family_invitations (family_id, token_hash, email, member_role, invited_by, expires_at)
    values (p_family_id, encode(sha256(convert_to(v_token, 'UTF8')), 'hex'), nullif(lower(trim(p_email)), ''), 'parent', auth.uid(), v_expires);
  return query select v_token, v_expires;
end $$;

create or replace function public.check_family_invitation(p_token text)
returns table (status text, family_name text, expires_at timestamptz) language plpgsql stable security definer set search_path = public as $$
declare
  r record;
begin
  select i.*, f.name as fname into r from public.family_invitations i join public.families f on f.id = i.family_id
    where i.token_hash = encode(sha256(convert_to(coalesce(p_token, ''), 'UTF8')), 'hex');
  if not found then return query select 'invalid'::text, null::text, null::timestamptz; return; end if;
  if r.revoked_at is not null then return query select 'revoked'::text, null::text, r.expires_at; return; end if;
  if r.accepted_at is not null then return query select 'used'::text, null::text, r.expires_at; return; end if;
  if r.expires_at < now() then return query select 'expired'::text, null::text, r.expires_at; return; end if;
  return query select 'valid'::text, r.fname::text, r.expires_at;
end $$;

create or replace function public.accept_family_invitation(p_token text, p_display_name text, p_role text)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
  r public.family_invitations;
  v_count int;
  v_max int;
begin
  if v_uid is null then raise exception 'Not signed in' using errcode = '28000'; end if;
  select * into r from public.family_invitations
    where token_hash = encode(sha256(convert_to(coalesce(p_token, ''), 'UTF8')), 'hex') for update;
  if not found then raise exception 'Invitation not found' using errcode = 'P0002'; end if;
  if r.revoked_at is not null then raise exception 'This invitation was revoked' using errcode = '22023'; end if;
  if r.accepted_at is not null then raise exception 'This invitation was already used' using errcode = '22023'; end if;
  if r.expires_at < now() then raise exception 'This invitation has expired' using errcode = '22023'; end if;
  if r.email is not null and r.email <> v_email then raise exception 'This invitation was sent to a different email address' using errcode = '42501'; end if;
  if exists (select 1 from public.family_members where family_id = r.family_id and user_id = v_uid) then return r.family_id; end if;
  if exists (select 1 from public.family_members where user_id = v_uid) then raise exception 'You already belong to a family' using errcode = '23505'; end if;
  select count(*) into v_count from public.family_members where family_id = r.family_id;
  select max_members into v_max from public.families where id = r.family_id;
  if v_count >= v_max then raise exception 'This family is full' using errcode = '23514'; end if;

  insert into public.profiles (id, display_name, role) values (v_uid, trim(p_display_name), p_role)
    on conflict (id) do update set display_name = excluded.display_name, role = excluded.role;
  insert into public.family_members (family_id, user_id, member_role) values (r.family_id, v_uid, r.member_role);
  update public.family_invitations set accepted_at = now(), accepted_by = v_uid where id = r.id;
  return r.family_id;
end $$;

create or replace function public.revoke_family_invitation(p_invitation_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  update public.family_invitations set revoked_at = now()
    where id = p_invitation_id and public.is_family_member(family_id) and accepted_at is null and revoked_at is null;
end $$;

-- ───────────── Privacy: leave / delete family data ─────────────
-- Owner: deletes the whole family workspace (cascade removes baby, records, journal, attachments rows).
-- Photos in Storage must be removed by the client first (it lists and deletes '<family_id>/' objects).
-- Co-parent: leaves the family (their membership is removed; shared records stay with the family).
create or replace function public.delete_my_family_data()
returns text language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_family uuid;
  v_role text;
begin
  if v_uid is null then raise exception 'Not signed in' using errcode = '28000'; end if;
  select family_id, member_role into v_family, v_role from public.family_members where user_id = v_uid limit 1;
  if v_family is null then return 'none'; end if;
  insert into public.data_deletion_requests (user_id, family_id, scope, status) values (v_uid, v_family, 'family', 'completed');
  if v_role = 'owner' then
    delete from public.families where id = v_family;
    return 'family_deleted';
  else
    delete from public.family_members where family_id = v_family and user_id = v_uid;
    return 'left_family';
  end if;
end $$;

-- ───────────── Admin (no access to private family data — aggregates only) ─────────────
create or replace function public.admin_overview()
returns jsonb language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_app_admin() then raise exception 'Admins only' using errcode = '42501'; end if;
  return jsonb_build_object(
    'families', (select count(*) from public.families),
    'parents', (select count(*) from public.family_members),
    'babies', (select count(*) from public.baby_profiles),
    'feedbackCount', (select count(*) from public.beta_feedback),
    'eventsLast7Days', (select count(*) from public.family_activity_events where created_at > now() - interval '7 days'),
    'activeFamiliesLast7Days', (select count(distinct family_id) from public.family_activity_events where created_at > now() - interval '7 days'),
    'betaAccess', coalesce((select jsonb_agg(jsonb_build_object('email', email, 'status', status, 'createdAt', created_at) order by created_at desc) from public.beta_access), '[]'::jsonb),
    'feedback', coalesce((select jsonb_agg(jsonb_build_object('feature', feature, 'rating', rating, 'feedback', feedback, 'bugDescription', bug_description, 'createdAt', created_at) order by created_at desc) from (select * from public.beta_feedback order by created_at desc limit 100) fb), '[]'::jsonb),
    'versions', coalesce((select jsonb_agg(jsonb_build_object('version', version, 'notes', notes, 'publishedAt', published_at) order by published_at desc) from public.app_versions), '[]'::jsonb)
  );
end $$;

create or replace function public.admin_set_beta_access(p_email text, p_status text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_app_admin() then raise exception 'Admins only' using errcode = '42501'; end if;
  if p_status not in ('invited','approved','revoked') then raise exception 'Invalid status'; end if;
  insert into public.beta_access (email, status, invited_by) values (lower(trim(p_email)), p_status, auth.uid())
    on conflict (lower(email)) do update set status = excluded.status;
end $$;

create or replace function public.admin_publish_version(p_version text, p_notes text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_app_admin() then raise exception 'Admins only' using errcode = '42501'; end if;
  insert into public.app_versions (version, notes, published_by) values (trim(p_version), coalesce(p_notes, ''), auth.uid())
    on conflict (version) do update set notes = excluded.notes, published_at = now();
end $$;

-- Function privileges: only signed-in users may call RPCs; internal helpers are not callable directly.
revoke all on function public.stamp_actor(), public.log_family_event(), public.actor_name(uuid) from public, anon, authenticated;
revoke all on function public.create_family_with_baby(text, text, text, text, date, date, boolean), public.create_family_invitation(uuid, text, int),
  public.check_family_invitation(text), public.accept_family_invitation(text, text, text), public.revoke_family_invitation(uuid),
  public.delete_my_family_data(), public.admin_overview(), public.admin_set_beta_access(text, text), public.admin_publish_version(text, text),
  public.has_beta_access() from public, anon;
grant execute on function public.create_family_with_baby(text, text, text, text, date, date, boolean), public.create_family_invitation(uuid, text, int),
  public.check_family_invitation(text), public.accept_family_invitation(text, text, text), public.revoke_family_invitation(uuid),
  public.delete_my_family_data(), public.admin_overview(), public.admin_set_beta_access(text, text), public.admin_publish_version(text, text),
  public.has_beta_access() to authenticated;

-- Invitation preview (family name only, for a valid unguessable token) is allowed before sign-in.
grant execute on function public.check_family_invitation(text) to anon;
