-- 0011: Solids & first foods, plus sleep tracker. Family-scoped like feed_logs, diaper_logs, and pump_logs.

create table public.solid_logs (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  logged_by uuid references public.profiles (id) on delete set null default auth.uid(),
  logged_at timestamptz not null default now(),
  food_name text not null check (char_length(food_name) between 1 and 80),
  food_category text not null check (food_category in (
    'fruit', 'veg', 'grain', 'protein', 'dairy', 'legume', 'combo'
  )),
  preparation text not null check (preparation in (
    'puree', 'mashed', 'soft_strips_blw', 'bite_sized', 'finger_food'
  )),
  portion text not null check (portion in ('taste', 'few_bites', 'half', 'full')),
  preference text not null check (preference in ('loved', 'liked', 'neutral', 'disliked', 'refused')),
  allergens text[] not null default '{}'::text[] check (
    allergens <@ array['milk', 'egg', 'peanut', 'tree_nut', 'soy', 'wheat', 'sesame', 'fish', 'shellfish']::text[]
  ),
  reaction text not null default 'none' check (reaction in (
    'none', 'mild_rash', 'hives', 'digestive', 'consult_doctor'
  )),
  reaction_notes text not null default '' check (char_length(reaction_notes) <= 2000),
  notes text not null default '' check (char_length(notes) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade
);
create index solid_logs_baby_logged_idx on public.solid_logs (baby_id, logged_at desc);
create index solid_logs_family_idx on public.solid_logs (family_id);
create index solid_logs_family_logged_idx on public.solid_logs (family_id, logged_at desc);
create index solid_logs_logged_by_idx on public.solid_logs (logged_by);

create table public.sleep_logs (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  logged_by uuid references public.profiles (id) on delete set null default auth.uid(),
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  duration_minutes int check (duration_minutes is null or duration_minutes >= 0),
  sleep_type text not null check (sleep_type in ('nap', 'night')),
  location text check (location is null or location in (
    'crib', 'bassinet', 'contact', 'stroller', 'car', 'carrier'
  )),
  quality text check (quality is null or quality in ('peaceful', 'restless', 'fussy')),
  notes text not null default '' check (char_length(notes) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade,
  check (ended_at is null or ended_at >= started_at)
);
create index sleep_logs_baby_started_idx on public.sleep_logs (baby_id, started_at desc);
create index sleep_logs_family_idx on public.sleep_logs (family_id);
create index sleep_logs_family_started_idx on public.sleep_logs (family_id, started_at desc);
create index sleep_logs_logged_by_idx on public.sleep_logs (logged_by);
create index sleep_logs_active_idx on public.sleep_logs (baby_id) where ended_at is null;

create trigger t_solid_logs_updated before update on public.solid_logs for each row execute function public.set_updated_at();
create trigger t_sleep_logs_updated before update on public.sleep_logs for each row execute function public.set_updated_at();

-- Fill duration from timestamps when the client omitted it; reject inverted ranges (also covered by CHECK).
create or replace function public.normalize_sleep_log()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.ended_at is not null and new.ended_at < new.started_at then
    raise exception 'Sleep end cannot be before start';
  end if;
  if new.ended_at is null then
    new.duration_minutes := null;
  elsif new.duration_minutes is null then
    new.duration_minutes := greatest(0, floor(extract(epoch from (new.ended_at - new.started_at)) / 60.0)::int);
  end if;
  return new;
end $$;

create trigger t_sleep_logs_normalize before insert or update on public.sleep_logs
  for each row execute function public.normalize_sleep_log();

-- Actor stamping: the database decides who logged the row (cannot impersonate the other parent).
create trigger t_solid_actor before insert on public.solid_logs for each row execute function public.stamp_actor('logged_by');
create trigger t_sleep_actor before insert on public.sleep_logs for each row execute function public.stamp_actor('logged_by');

-- Family activity feed: extend allowed kinds, then log new tracker rows.
alter table public.family_activity_events drop constraint if exists family_activity_events_kind_check;
alter table public.family_activity_events add constraint family_activity_events_kind_check
  check (kind in (
    'activity_completed', 'lesson_completed', 'observation_recorded', 'memory_added',
    'member_joined', 'baby_updated', 'feed_logged', 'diaper_logged', 'pump_logged',
    'solid_logged', 'sleep_logged'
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
  else
    return new;
  end if;
  insert into public.family_activity_events (family_id, actor_id, kind, subject, summary) values (new.family_id, v_actor, v_kind, v_subject, v_summary);
  return new;
end $$;

create trigger t_solid_event after insert on public.solid_logs for each row execute function public.log_family_event();
create trigger t_sleep_event after insert or update on public.sleep_logs for each row execute function public.log_family_event();

-- RLS: same family-membership pattern as journal_entries, feed_logs, and pump_logs.
alter table public.solid_logs enable row level security;
alter table public.sleep_logs enable row level security;

create policy solid_select on public.solid_logs for select to authenticated using (public.is_family_member(family_id));
create policy solid_insert on public.solid_logs for insert to authenticated with check (public.is_family_member(family_id));
create policy solid_update on public.solid_logs for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));
create policy solid_delete on public.solid_logs for delete to authenticated using (public.is_family_member(family_id));

create policy sleep_select on public.sleep_logs for select to authenticated using (public.is_family_member(family_id));
create policy sleep_insert on public.sleep_logs for insert to authenticated with check (public.is_family_member(family_id));
create policy sleep_update on public.sleep_logs for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));
create policy sleep_delete on public.sleep_logs for delete to authenticated using (public.is_family_member(family_id));

revoke all on public.solid_logs, public.sleep_logs from anon;
grant select, insert, update, delete on table public.solid_logs, public.sleep_logs to authenticated;

revoke all on function public.normalize_sleep_log() from public, anon, authenticated;

-- Realtime so a meal or sleep logged on one phone appears for the other parent.
do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'solid_logs') then
    alter publication supabase_realtime add table public.solid_logs;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'sleep_logs') then
    alter publication supabase_realtime add table public.sleep_logs;
  end if;
end $$;
