-- 0002: core schema. UUID primary keys, FKs, timestamps, indexes, unique constraints.

-- ───────────── Public curriculum (read-only to clients; editable by app admins) ─────────────
create table public.curriculum_weeks (
  id uuid primary key default gen_random_uuid(),
  week int not null unique check (week between 1 and 52),
  status text not null default 'planned' check (status in ('published', 'planned')),
  chapter text not null,
  mascot text not null,
  accent text not null,
  intro text not null default '',
  skill_slug text,
  content jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.developmental_skills (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null,
  category text not null check (category in ('physical','cognitive','vision-hearing','communication','social-emotional','fine-motor','gross-motor')),
  description text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.parenting_lessons (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  category text not null,
  read_minutes int not null default 3 check (read_minutes > 0),
  content jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.activity_definitions (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  category text not null,
  duration text not null default '',
  content jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ───────────── Accounts & families ─────────────
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 60),
  role text not null default 'Caregiver' check (role in ('Dad','Mom','Guardian','Caregiver')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.families (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 80),
  created_by uuid references public.profiles (id) on delete set null,
  -- Private family beta: the two parents only. Raise deliberately if caregivers are ever added.
  max_members int not null default 2 check (max_members between 1 and 6),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.family_members (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- 'owner' = creating parent, 'parent' = invited co-parent with equal access.
  -- 'caregiver' is reserved in the schema for the future and is not offered in the UI.
  member_role text not null default 'parent' check (member_role in ('owner','parent','caregiver')),
  joined_at timestamptz not null default now(),
  unique (family_id, user_id)
);
create index family_members_user_idx on public.family_members (user_id);

create table public.family_invitations (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  token_hash text not null unique,              -- sha256(token); the raw token is never stored
  email text,                                   -- optional: restrict to this address
  member_role text not null default 'parent' check (member_role in ('parent','caregiver')),
  invited_by uuid references public.profiles (id) on delete set null,
  expires_at timestamptz not null,
  accepted_at timestamptz,
  accepted_by uuid references public.profiles (id) on delete set null,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);
create index family_invitations_family_idx on public.family_invitations (family_id);

create table public.baby_profiles (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  nickname text not null check (char_length(nickname) between 1 and 40),
  date_of_birth date not null,
  due_date date,
  use_corrected_age boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, family_id)                        -- target for composite FKs (keeps child rows in the same family)
);
create index baby_profiles_family_idx on public.baby_profiles (family_id);

-- ───────────── Family records (all carry family_id for RLS + composite FK to the baby) ─────────────
create table public.developmental_observations (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  skill_slug text not null references public.developmental_skills (slug) on update cascade,
  status text not null check (status in ('observed','not_yet','unsure')),
  observed_on date,
  notes text not null default '' check (char_length(notes) <= 2000),
  recorded_by uuid references public.profiles (id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade,
  unique (baby_id, skill_slug)
);
create index developmental_observations_family_idx on public.developmental_observations (family_id);

create table public.activity_completions (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  activity_slug text not null references public.activity_definitions (slug) on update cascade,
  completed_on date not null default current_date,
  feedback text not null default '' check (char_length(feedback) <= 1000),
  completed_by uuid references public.profiles (id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade,
  unique (baby_id, activity_slug, completed_on)  -- prevents duplicate completions when both parents tap at once
);
create index activity_completions_family_idx on public.activity_completions (family_id, completed_on desc);

create table public.lesson_completions (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  lesson_slug text not null references public.parenting_lessons (slug) on update cascade,
  completed_by uuid references public.profiles (id) on delete set null default auth.uid(),
  completed_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade,
  unique (baby_id, lesson_slug)
);
create index lesson_completions_family_idx on public.lesson_completions (family_id);

create table public.journal_entries (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  baby_id uuid not null,
  category text not null check (category in ('first-smile','first-coo','first-head-lift','first-eye-contact','bonding','observation','custom')),
  title text not null check (char_length(title) between 1 and 120),
  description text not null default '' check (char_length(description) <= 5000),
  entry_date date not null default current_date,
  baby_age_days int not null default 0 check (baby_age_days >= 0),
  author_id uuid references public.profiles (id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (baby_id, family_id) references public.baby_profiles (id, family_id) on delete cascade
);
create index journal_entries_family_idx on public.journal_entries (family_id, entry_date desc);

create table public.journal_attachments (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  journal_entry_id uuid not null references public.journal_entries (id) on delete cascade,
  storage_path text not null unique,            -- '<family_id>/<entry_id>/<file>' in the private 'family-photos' bucket
  mime_type text not null default 'image/jpeg',
  uploaded_by uuid references public.profiles (id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  check (split_part(storage_path, '/', 1) = family_id::text)
);
create index journal_attachments_entry_idx on public.journal_attachments (journal_entry_id);

create table public.family_activity_events (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  actor_id uuid references public.profiles (id) on delete set null,
  kind text not null check (kind in ('activity_completed','lesson_completed','observation_recorded','memory_added','member_joined','baby_updated')),
  subject text not null default '',
  summary text not null,
  created_at timestamptz not null default now()
);
create index family_activity_events_family_idx on public.family_activity_events (family_id, created_at desc);

-- ───────────── Beta program, admin, privacy ─────────────
create table public.app_admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

create table public.beta_access (
  id uuid primary key default gen_random_uuid(),
  email text not null,
  status text not null default 'approved' check (status in ('invited','approved','revoked')),
  note text not null default '',
  invited_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index beta_access_email_idx on public.beta_access (lower(email));

create table public.beta_feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete set null default auth.uid(),
  feature text not null check (char_length(feature) between 1 and 80),
  rating int not null check (rating between 1 and 5),
  feedback text not null default '' check (char_length(feedback) <= 4000),
  bug_description text not null default '' check (char_length(bug_description) <= 4000),
  screenshot_path text,
  app_version text not null default '5.0',
  created_at timestamptz not null default now()
);

create table public.app_versions (
  id uuid primary key default gen_random_uuid(),
  version text not null unique,
  notes text not null default '',
  published_by uuid references auth.users (id) on delete set null,
  published_at timestamptz not null default now()
);

create table public.data_deletion_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete set null default auth.uid(),
  family_id uuid references public.families (id) on delete set null,
  scope text not null check (scope in ('account','family')),
  status text not null default 'requested' check (status in ('requested','completed')),
  created_at timestamptz not null default now()
);

-- updated_at triggers
create trigger t_curriculum_weeks_updated before update on public.curriculum_weeks for each row execute function public.set_updated_at();
create trigger t_developmental_skills_updated before update on public.developmental_skills for each row execute function public.set_updated_at();
create trigger t_parenting_lessons_updated before update on public.parenting_lessons for each row execute function public.set_updated_at();
create trigger t_activity_definitions_updated before update on public.activity_definitions for each row execute function public.set_updated_at();
create trigger t_profiles_updated before update on public.profiles for each row execute function public.set_updated_at();
create trigger t_families_updated before update on public.families for each row execute function public.set_updated_at();
create trigger t_baby_profiles_updated before update on public.baby_profiles for each row execute function public.set_updated_at();
create trigger t_observations_updated before update on public.developmental_observations for each row execute function public.set_updated_at();
create trigger t_journal_updated before update on public.journal_entries for each row execute function public.set_updated_at();
create trigger t_beta_access_updated before update on public.beta_access for each row execute function public.set_updated_at();

insert into public.app_versions (version, notes) values ('5.0', 'Family Cloud Edition — private family beta.');
