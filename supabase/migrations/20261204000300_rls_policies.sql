-- 0003: Row Level Security. Every private table is isolated by family membership.
-- A user can only ever read/write rows whose family_id belongs to a family they are a member of.
-- App admins get NO access to family records, journals or photos through these policies.

create or replace function public.is_family_member(p_family_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.family_members m where m.family_id = p_family_id and m.user_id = auth.uid());
$$;

create or replace function public.is_family_owner(p_family_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.family_members m where m.family_id = p_family_id and m.user_id = auth.uid() and m.member_role = 'owner');
$$;

create or replace function public.shares_family_with(p_user_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.family_members a join public.family_members b on a.family_id = b.family_id
    where a.user_id = auth.uid() and b.user_id = p_user_id
  );
$$;

create or replace function public.is_app_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.app_admins a where a.user_id = auth.uid());
$$;

revoke all on function public.is_family_member(uuid), public.is_family_owner(uuid), public.shares_family_with(uuid), public.is_app_admin() from public, anon;
grant execute on function public.is_family_member(uuid), public.is_family_owner(uuid), public.shares_family_with(uuid), public.is_app_admin() to authenticated;

-- Enable RLS everywhere
alter table public.curriculum_weeks enable row level security;
alter table public.developmental_skills enable row level security;
alter table public.parenting_lessons enable row level security;
alter table public.activity_definitions enable row level security;
alter table public.profiles enable row level security;
alter table public.families enable row level security;
alter table public.family_members enable row level security;
alter table public.family_invitations enable row level security;
alter table public.baby_profiles enable row level security;
alter table public.developmental_observations enable row level security;
alter table public.activity_completions enable row level security;
alter table public.lesson_completions enable row level security;
alter table public.journal_entries enable row level security;
alter table public.journal_attachments enable row level security;
alter table public.family_activity_events enable row level security;
alter table public.app_admins enable row level security;
alter table public.beta_access enable row level security;
alter table public.beta_feedback enable row level security;
alter table public.app_versions enable row level security;
alter table public.data_deletion_requests enable row level security;

-- Public curriculum: readable by everyone, writable only by app admins ("publish curriculum updates").
create policy curriculum_weeks_read on public.curriculum_weeks for select to anon, authenticated using (true);
create policy curriculum_weeks_admin on public.curriculum_weeks for all to authenticated using (public.is_app_admin()) with check (public.is_app_admin());
create policy developmental_skills_read on public.developmental_skills for select to anon, authenticated using (true);
create policy developmental_skills_admin on public.developmental_skills for all to authenticated using (public.is_app_admin()) with check (public.is_app_admin());
create policy parenting_lessons_read on public.parenting_lessons for select to anon, authenticated using (true);
create policy parenting_lessons_admin on public.parenting_lessons for all to authenticated using (public.is_app_admin()) with check (public.is_app_admin());
create policy activity_definitions_read on public.activity_definitions for select to anon, authenticated using (true);
create policy activity_definitions_admin on public.activity_definitions for all to authenticated using (public.is_app_admin()) with check (public.is_app_admin());
create policy app_versions_read on public.app_versions for select to anon, authenticated using (true);

-- Profiles: yourself, plus people who share a family with you (to show "Mom completed tummy time").
create policy profiles_select on public.profiles for select to authenticated using (id = (select auth.uid()) or public.shares_family_with(id));
create policy profiles_insert on public.profiles for insert to authenticated with check (id = (select auth.uid()));
create policy profiles_update on public.profiles for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- Families & membership: read if member; name editable by members. Creation/joining only via RPCs.
create policy families_select on public.families for select to authenticated using (public.is_family_member(id));
create policy families_update on public.families for update to authenticated using (public.is_family_member(id)) with check (public.is_family_member(id));
create policy family_members_select on public.family_members for select to authenticated using (public.is_family_member(family_id));
create policy family_invitations_select on public.family_invitations for select to authenticated using (public.is_family_member(family_id));

-- Baby profiles
create policy baby_select on public.baby_profiles for select to authenticated using (public.is_family_member(family_id));
create policy baby_insert on public.baby_profiles for insert to authenticated with check (public.is_family_member(family_id));
create policy baby_update on public.baby_profiles for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));

-- Family records: full CRUD for members of that family only (co-parents have equal access).
create policy obs_select on public.developmental_observations for select to authenticated using (public.is_family_member(family_id));
create policy obs_insert on public.developmental_observations for insert to authenticated with check (public.is_family_member(family_id));
create policy obs_update on public.developmental_observations for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));
create policy obs_delete on public.developmental_observations for delete to authenticated using (public.is_family_member(family_id));

create policy act_select on public.activity_completions for select to authenticated using (public.is_family_member(family_id));
create policy act_insert on public.activity_completions for insert to authenticated with check (public.is_family_member(family_id));
create policy act_update on public.activity_completions for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));
create policy act_delete on public.activity_completions for delete to authenticated using (public.is_family_member(family_id));

create policy les_select on public.lesson_completions for select to authenticated using (public.is_family_member(family_id));
create policy les_insert on public.lesson_completions for insert to authenticated with check (public.is_family_member(family_id));
create policy les_delete on public.lesson_completions for delete to authenticated using (public.is_family_member(family_id));

create policy jou_select on public.journal_entries for select to authenticated using (public.is_family_member(family_id));
create policy jou_insert on public.journal_entries for insert to authenticated with check (public.is_family_member(family_id));
create policy jou_update on public.journal_entries for update to authenticated using (public.is_family_member(family_id)) with check (public.is_family_member(family_id));
create policy jou_delete on public.journal_entries for delete to authenticated using (public.is_family_member(family_id));

create policy att_select on public.journal_attachments for select to authenticated using (public.is_family_member(family_id));
create policy att_insert on public.journal_attachments for insert to authenticated with check (public.is_family_member(family_id));
create policy att_delete on public.journal_attachments for delete to authenticated using (public.is_family_member(family_id));

-- Activity feed: read-only for members; rows are written by SECURITY DEFINER triggers.
create policy events_select on public.family_activity_events for select to authenticated using (public.is_family_member(family_id));

-- Beta feedback: users insert and read their own. Admins read through admin_overview().
create policy feedback_insert on public.beta_feedback for insert to authenticated with check (user_id = (select auth.uid()));
create policy feedback_select_own on public.beta_feedback for select to authenticated using (user_id = (select auth.uid()));

-- Deletion requests: own rows only.
create policy deletion_insert on public.data_deletion_requests for insert to authenticated with check (user_id = (select auth.uid()));
create policy deletion_select on public.data_deletion_requests for select to authenticated using (user_id = (select auth.uid()));

-- app_admins and beta_access: no client policies at all (deny by default). Managed via SECURITY DEFINER RPCs / SQL editor.

-- Defense in depth: anonymous visitors cannot touch private tables even if a policy were misconfigured.
revoke all on public.profiles, public.families, public.family_members, public.family_invitations, public.baby_profiles,
  public.developmental_observations, public.activity_completions, public.lesson_completions, public.journal_entries,
  public.journal_attachments, public.family_activity_events, public.app_admins, public.beta_access, public.beta_feedback,
  public.data_deletion_requests from anon;

-- Privileges: RLS is not enough — roles also need table GRANT (Data API).
grant usage on schema public to anon, authenticated;

grant select on table public.curriculum_weeks, public.developmental_skills, public.parenting_lessons,
  public.activity_definitions, public.app_versions to anon, authenticated;

grant select, insert, update on table public.profiles to authenticated;
grant select, update on table public.families to authenticated;
grant select on table public.family_members, public.family_invitations, public.family_activity_events to authenticated;
grant select, insert, update on table public.baby_profiles to authenticated;
grant select, insert, update, delete on table public.developmental_observations, public.activity_completions,
  public.lesson_completions, public.journal_entries, public.journal_attachments to authenticated;
grant select, insert on table public.beta_feedback, public.data_deletion_requests to authenticated;
-- app_admins and beta_access stay revoked (admin RPCs only).
