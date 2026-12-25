-- 0012: WHO growth measurements, tummy time / play activities, and health logs.
-- Family-scoped like solid_logs and sleep_logs.

create table public.growth_logs (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  logged_by uuid references public.profiles (id) on delete set null default auth.uid(),
  measured_at timestamptz not null default now(),
  weight_kg numeric(6, 3) check (weight_kg is null or (weight_kg > 0 and weight_kg <= 40)),
  length_cm numeric(6, 2) check (length_cm is null or (length_cm > 0 and length_cm <= 140)),
  head_cm numeric(6, 2) check (head_cm is null or (head_cm > 0 and head_cm <= 70)),
  notes text not null default '' check (char_length(notes) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade,
  check (weight_kg is not null or length_cm is not null or head_cm is not null)
);
create index growth_logs_baby_measured_idx on public.growth_logs (baby_id, measured_at desc);
create index growth_logs_family_idx on public.growth_logs (family_id);
create index growth_logs_family_measured_idx on public.growth_logs (family_id, measured_at desc);
create index growth_logs_logged_by_idx on public.growth_logs (logged_by);

create table public.activity_logs (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  logged_by uuid references public.profiles (id) on delete set null default auth.uid(),
  activity_type text not null check (activity_type in (
    'tummy_time', 'bath', 'story_time', 'outdoor_walk', 'skin_to_skin', 'play'
  )),
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  duration_minutes int check (duration_minutes is null or duration_minutes >= 0),
  notes text not null default '' check (char_length(notes) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade,
  check (ended_at is null or ended_at >= started_at)
);
create index activity_logs_baby_started_idx on public.activity_logs (baby_id, started_at desc);
create index activity_logs_family_idx on public.activity_logs (family_id);
create index activity_logs_family_started_idx on public.activity_logs (family_id, started_at desc);
create index activity_logs_logged_by_idx on public.activity_logs (logged_by);
create index activity_logs_active_idx on public.activity_logs (baby_id) where ended_at is null;

create table public.health_logs (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  logged_by uuid references public.profiles (id) on delete set null default auth.uid(),
  logged_at timestamptz not null default now(),
  entry_type text not null check (entry_type in (
    'medication', 'vitamin', 'temperature', 'vaccine', 'symptom', 'teething'
  )),
  name text not null check (char_length(name) between 1 and 80),
  dosage text check (dosage is null or char_length(dosage) <= 80),
  temperature_c numeric(4, 2) check (temperature_c is null or (temperature_c >= 30 and temperature_c <= 45)),
  tooth_code text check (tooth_code is null or char_length(tooth_code) <= 16),
  notes text not null default '' check (char_length(notes) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade
);
create index health_logs_baby_logged_idx on public.health_logs (baby_id, logged_at desc);
create index health_logs_family_idx on public.health_logs (family_id);
create index health_logs_family_logged_idx on public.health_logs (family_id, logged_at desc);
create index health_logs_logged_by_idx on public.health_logs (logged_by);
create index health_logs_tooth_idx on public.health_logs (baby_id, tooth_code) where tooth_code is not null;

create trigger t_growth_logs_updated before update on public.growth_logs for each row execute function public.set_updated_at();
create trigger t_activity_logs_updated before update on public.activity_logs for each row execute function public.set_updated_at();
create trigger t_health_logs_updated before update on public.health_logs for each row execute function public.set_updated_at();

-- Fill duration from timestamps when the client omitted it; reject inverted ranges (also covered by CHECK).
create or replace function public.normalize_activity_log()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.ended_at is not null and new.ended_at < new.started_at then
    raise exception 'Activity end cannot be before start';
  end if;
  if new.ended_at is null then
    new.duration_minutes := null;
  elsif new.duration_minutes is null then
    new.duration_minutes := greatest(0, floor(extract(epoch from (new.ended_at - new.started_at)) / 60.0)::int);
  end if;
  return new;
end $$;

create trigger t_activity_logs_normalize before insert or update on public.activity_logs
  for each row execute function public.normalize_activity_log();

-- Actor stamping: the database decides who logged the row (cannot impersonate the other parent).
create trigger t_growth_actor before insert on public.growth_logs for each row execute function public.stamp_actor('logged_by');
create trigger t_activity_actor before insert on public.activity_logs for each row execute function public.stamp_actor('logged_by');
create trigger t_health_actor before insert on public.health_logs for each row execute function public.stamp_actor('logged_by');

-- Family activity feed: extend allowed kinds, then log new tracker rows.
alter table public.family_activity_events drop constraint if exists family_activity_events_kind_check;
alter table public.family_activity_events add constraint family_activity_events_kind_check
  check (kind in (
    'activity_completed', 'lesson_completed', 'observation_recorded', 'memory_added',
    'member_joined', 'baby_updated', 'feed_logged', 'diaper_logged', 'pump_logged',
    'solid_logged', 'sleep_logged', 'growth_logged', 'play_logged', 'health_logged'
  ));

create or replace function public.log_family_event()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_actor uuid := coalesce(auth.uid(), null);
  v_kind text;
  v_subject text;
  v_summary text;
  v_feed_label text;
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
  elsif tg_table_name = 'feed_logs' then
    v_actor := coalesce(v_actor, new.created_by); v_kind := 'feed_logged'; v_subject := new.id::text;
    v_feed_label := case new.feed_type
      when 'breast_nursing_left' then 'nursing (left)'
      when 'breast_nursing_right' then 'nursing (right)'
      when 'breast_nursing_both' then 'nursing (both sides)'
      when 'breast_milk_bottle' then 'a breast-milk bottle'
      when 'formula_bottle' then 'a formula bottle'
      else 'a feed'
    end;
    v_summary := public.actor_name(v_actor) || ' logged ' || v_feed_label;
  elsif tg_table_name = 'diaper_logs' then
    v_actor := coalesce(v_actor, new.created_by); v_kind := 'diaper_logged'; v_subject := new.id::text;
    v_summary := public.actor_name(v_actor) || ' logged a ' || new.diaper_type || ' diaper';
  elsif tg_table_name = 'pump_logs' then
    v_actor := coalesce(v_actor, new.created_by); v_kind := 'pump_logged'; v_subject := new.id::text;
    v_summary := public.actor_name(v_actor) || ' logged a pump session';
  elsif tg_table_name = 'solid_logs' then
    v_actor := coalesce(v_actor, new.logged_by); v_kind := 'solid_logged'; v_subject := new.id::text;
    v_summary := public.actor_name(v_actor) || ' logged a solid meal: ' || new.food_name;
  elsif tg_table_name = 'sleep_logs' then
    if tg_op = 'INSERT' and new.ended_at is null then
      v_actor := coalesce(v_actor, new.logged_by); v_kind := 'sleep_logged'; v_subject := new.id::text;
      v_summary := public.actor_name(v_actor) || ' started ' || case new.sleep_type when 'night' then 'night sleep' else 'a nap' end;
    elsif tg_op = 'UPDATE' and old.ended_at is null and new.ended_at is not null then
      v_actor := coalesce(v_actor, new.logged_by); v_kind := 'sleep_logged'; v_subject := new.id::text;
      v_summary := public.actor_name(v_actor) || ' ended ' || case new.sleep_type when 'night' then 'night sleep' else 'a nap' end;
    elsif tg_op = 'INSERT' then
      v_actor := coalesce(v_actor, new.logged_by); v_kind := 'sleep_logged'; v_subject := new.id::text;
      v_summary := public.actor_name(v_actor) || ' logged ' || case new.sleep_type when 'night' then 'night sleep' else 'a nap' end;
    else
      return new;
    end if;
  elsif tg_table_name = 'growth_logs' then
    v_actor := coalesce(v_actor, new.logged_by); v_kind := 'growth_logged'; v_subject := new.id::text;
    v_summary := public.actor_name(v_actor) || ' logged a growth measurement';
  elsif tg_table_name = 'activity_logs' then
    if tg_op = 'INSERT' and new.ended_at is null then
      v_actor := coalesce(v_actor, new.logged_by); v_kind := 'play_logged'; v_subject := new.id::text;
      v_summary := public.actor_name(v_actor) || ' started ' || replace(new.activity_type, '_', ' ');
    elsif tg_op = 'UPDATE' and old.ended_at is null and new.ended_at is not null then
      v_actor := coalesce(v_actor, new.logged_by); v_kind := 'play_logged'; v_subject := new.id::text;
      v_summary := public.actor_name(v_actor) || ' ended ' || replace(new.activity_type, '_', ' ');
    elsif tg_op = 'INSERT' then
      v_actor := coalesce(v_actor, new.logged_by); v_kind := 'play_logged'; v_subject := new.id::text;
      v_summary := public.actor_name(v_actor) || ' logged ' || replace(new.activity_type, '_', ' ');
    else
      return new;
    end if;
  elsif tg_table_name = 'health_logs' then
    v_actor := coalesce(v_actor, new.logged_by); v_kind := 'health_logged'; v_subject := new.id::text;
    v_summary := public.actor_name(v_actor) || ' logged ' || new.entry_type || ': ' || new.name;
  else
    return new;
  end if;
  insert into public.family_activity_events (family_id, actor_id, kind, subject, summary) values (new.family_id, v_actor, v_kind, v_subject, v_summary);
  return new;
end $$;

create trigger t_growth_event after insert on public.growth_logs for each row execute function public.log_family_event();
create trigger t_activity_event after insert or update on public.activity_logs for each row execute function public.log_family_event();
create trigger t_health_event after insert on public.health_logs for each row execute function public.log_family_event();

-- RLS: same family-membership pattern as journal_entries, feed_logs, solid_logs, and sleep_logs.
alter table public.growth_logs enable row level security;
alter table public.activity_logs enable row level security;
alter table public.health_logs enable row level security;

create policy growth_select on public.growth_logs for select to authenticated using (public.is_family_member(family_id));
create policy growth_insert on public.growth_logs for insert to authenticated with check (public.is_family_member(family_id));
create policy growth_update on public.growth_logs for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));
create policy growth_delete on public.growth_logs for delete to authenticated using (public.is_family_member(family_id));

create policy activity_log_select on public.activity_logs for select to authenticated using (public.is_family_member(family_id));
create policy activity_log_insert on public.activity_logs for insert to authenticated with check (public.is_family_member(family_id));
create policy activity_log_update on public.activity_logs for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));
create policy activity_log_delete on public.activity_logs for delete to authenticated using (public.is_family_member(family_id));

create policy health_select on public.health_logs for select to authenticated using (public.is_family_member(family_id));
create policy health_insert on public.health_logs for insert to authenticated with check (public.is_family_member(family_id));
create policy health_update on public.health_logs for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));
create policy health_delete on public.health_logs for delete to authenticated using (public.is_family_member(family_id));

revoke all on public.growth_logs, public.activity_logs, public.health_logs from anon;
grant select, insert, update, delete on table public.growth_logs, public.activity_logs, public.health_logs to authenticated;

revoke all on function public.normalize_activity_log() from public, anon, authenticated;

-- Realtime so a measurement, tummy-time session, or health entry logged on one phone appears for the other parent.
do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'growth_logs') then
    alter publication supabase_realtime add table public.growth_logs;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'activity_logs') then
    alter publication supabase_realtime add table public.activity_logs;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'health_logs') then
    alter publication supabase_realtime add table public.health_logs;
  end if;
end $$;
