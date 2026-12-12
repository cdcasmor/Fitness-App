-- MONOLITH core schema: profiles, exercise catalogue, programs (docs/04_DATA_MODEL.md).
-- Every user-owned table has user_id + RLS "own rows" (LOCKED). Child tables also carry
-- user_id and a composite FK to their parent so a row can never point at another user's parent.

-- True if tz is a time zone name Postgres knows (e.g. 'America/Chicago').
create function public.is_valid_timezone(tz text) returns boolean
language plpgsql immutable set search_path = '' as $$
begin
  perform now() at time zone tz;
  return true;
exception when others then
  return false;
end $$;

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  dob date not null,
  sex text,
  height_cm numeric(5, 1),
  -- Chosen in onboarding; the app pre-fills the device's zone and the user can change it.
  timezone text not null check (public.is_valid_timezone(timezone)),
  units text not null default 'metric' check (units in ('metric', 'imperial')),
  experience text check (experience in ('beginner', 'intermediate', 'advanced')),
  days_per_week smallint check (days_per_week between 1 and 7),
  goal text,
  equipment jsonb not null default '[]'::jsonb,
  limitations text,
  weekly_mileage_km numeric(6, 1),
  checkins_mandatory boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
create policy "own rows" on public.profiles for all to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- Global catalogue: readable by signed-in users, written only by service role / migrations.
create table public.exercises (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  pattern text,
  primary_muscle text,
  secondary_muscles text[] not null default '{}',
  equipment text,
  is_compound boolean not null default false,
  contraindications text[] not null default '{}'
);
alter table public.exercises enable row level security;
create policy "catalogue read" on public.exercises for select to authenticated using (true);

create table public.one_rep_maxes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  exercise_id uuid not null references public.exercises (id),
  kg numeric(6, 2) not null check (kg > 0),
  source text not null check (source in ('tested', 'estimated')),
  recorded_at timestamptz not null default now()
);
create index on public.one_rep_maxes (user_id, exercise_id, recorded_at desc);

create table public.programs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null,
  goal text,
  split text,
  weeks smallint not null default 6,
  status text not null default 'active' check (status in ('active', 'archived')),
  version int not null default 1,
  parent_version_id uuid,
  created_at timestamptz not null default now(),
  unique (id, user_id),
  foreign key (parent_version_id, user_id) references public.programs (id, user_id)
);
create unique index programs_one_active on public.programs (user_id) where status = 'active';

create table public.program_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  program_id uuid not null,
  week smallint not null check (week >= 1),
  day_index smallint not null check (day_index >= 0),
  label text not null,
  is_deload boolean not null default false,
  unique (id, user_id),
  foreign key (program_id, user_id) references public.programs (id, user_id) on delete cascade
);

create table public.prescriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  program_session_id uuid not null,
  block smallint not null check (block in (1, 2, 3)),
  "order" smallint not null,
  exercise_id uuid not null references public.exercises (id),
  sets smallint not null check (sets > 0),
  reps_min smallint not null check (reps_min > 0),
  reps_max smallint not null,
  load_kg numeric(6, 2),
  rpe_target numeric(3, 1) check (rpe_target between 1 and 10),
  rest_s smallint,
  source text not null check (source in ('nsod', 'refine')),
  reason text,
  unique (id, user_id),
  check (reps_max >= reps_min),
  foreign key (program_session_id, user_id)
    references public.program_sessions (id, user_id) on delete cascade
);
