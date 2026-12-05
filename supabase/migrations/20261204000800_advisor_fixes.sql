-- 0008: fixes from Supabase advisors (applied after 0001–0007).
-- Performance: one permissive SELECT policy per role on curriculum tables. The *_admin "for all" policies were
-- redundant (authenticated has only SELECT privilege on these tables); curriculum changes ship as migrations.
drop policy if exists curriculum_weeks_admin on public.curriculum_weeks;
drop policy if exists developmental_skills_admin on public.developmental_skills;
drop policy if exists parenting_lessons_admin on public.parenting_lessons;
drop policy if exists activity_definitions_admin on public.activity_definitions;

-- Performance: cover the foreign keys used by cascades and family-scoped lookups.
create index if not exists developmental_observations_baby_family_idx on public.developmental_observations (baby_id, family_id);
create index if not exists activity_completions_baby_family_idx on public.activity_completions (baby_id, family_id);
create index if not exists lesson_completions_baby_family_idx on public.lesson_completions (baby_id, family_id);
create index if not exists journal_entries_baby_family_idx on public.journal_entries (baby_id, family_id);
create index if not exists journal_attachments_family_idx on public.journal_attachments (family_id);
create index if not exists developmental_observations_skill_idx on public.developmental_observations (skill_slug);
create index if not exists activity_completions_activity_idx on public.activity_completions (activity_slug);
create index if not exists lesson_completions_lesson_idx on public.lesson_completions (lesson_slug);
create index if not exists data_deletion_requests_family_idx on public.data_deletion_requests (family_id);
create index if not exists beta_feedback_user_idx on public.beta_feedback (user_id);
