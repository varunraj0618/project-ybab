-- 0010: Pumping tracker. Family-scoped like feed_logs and diaper_logs.
-- Canonical volume is millilitres (left_ml / right_ml / total_ml); the apps convert oz ↔ mL in the UI.

create table public.pump_logs (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  created_by uuid references public.profiles (id) on delete set null default auth.uid(),
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  duration_seconds int check (duration_seconds is null or duration_seconds >= 0),
  left_ml numeric(8, 2) check (left_ml is null or (left_ml >= 0 and left_ml <= 2000)),
  right_ml numeric(8, 2) check (right_ml is null or (right_ml >= 0 and right_ml <= 2000)),
  total_ml numeric(8, 2) check (total_ml is null or (total_ml >= 0 and total_ml <= 4000)),
  notes text not null default '' check (char_length(notes) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade,
  check (ended_at is null or ended_at >= started_at)
);
create index pump_logs_family_started_idx on public.pump_logs (family_id, started_at desc);
create index pump_logs_baby_family_idx on public.pump_logs (baby_id, family_id);
create index pump_logs_created_by_idx on public.pump_logs (created_by);

create trigger t_pump_logs_updated before update on public.pump_logs for each row execute function public.set_updated_at();

-- Fill duration from timestamps when the client omitted it; fill total from left+right when needed.
create or replace function public.normalize_pump_log()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.ended_at is not null and new.ended_at < new.started_at then
    raise exception 'Pump end cannot be before start';
  end if;
  if new.duration_seconds is null and new.ended_at is not null then
    new.duration_seconds := greatest(0, floor(extract(epoch from (new.ended_at - new.started_at)))::int);
  end if;
  if new.total_ml is null and (new.left_ml is not null or new.right_ml is not null) then
    new.total_ml := coalesce(new.left_ml, 0) + coalesce(new.right_ml, 0);
  end if;
  return new;
end $$;

create trigger t_pump_logs_normalize before insert or update on public.pump_logs
  for each row execute function public.normalize_pump_log();

create trigger t_pump_actor before insert on public.pump_logs for each row execute function public.stamp_actor('created_by');

alter table public.family_activity_events drop constraint if exists family_activity_events_kind_check;
alter table public.family_activity_events add constraint family_activity_events_kind_check
  check (kind in (
    'activity_completed', 'lesson_completed', 'observation_recorded', 'memory_added',
    'member_joined', 'baby_updated', 'feed_logged', 'diaper_logged', 'pump_logged'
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
  else
    return new;
  end if;
  insert into public.family_activity_events (family_id, actor_id, kind, subject, summary) values (new.family_id, v_actor, v_kind, v_subject, v_summary);
  return new;
end $$;

create trigger t_pump_event after insert on public.pump_logs for each row execute function public.log_family_event();

alter table public.pump_logs enable row level security;

create policy pump_select on public.pump_logs for select to authenticated using (public.is_family_member(family_id));
create policy pump_insert on public.pump_logs for insert to authenticated with check (public.is_family_member(family_id));
create policy pump_update on public.pump_logs for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));
create policy pump_delete on public.pump_logs for delete to authenticated using (public.is_family_member(family_id));

revoke all on public.pump_logs from anon;
grant select, insert, update, delete on table public.pump_logs to authenticated;

revoke all on function public.normalize_pump_log() from public, anon, authenticated;

do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'pump_logs') then
    alter publication supabase_realtime add table public.pump_logs;
  end if;
end $$;
