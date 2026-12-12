-- Training logs and readiness/health data (docs/04_DATA_MODEL.md).

create table public.workout_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  program_session_id uuid,
  started_at timestamptz not null,
  ended_at timestamptz,
  avg_rpe numeric(3, 1),
  total_volume_kg numeric(10, 2),
  notes text,
  client_id uuid not null,
  unique (id, user_id),
  unique (user_id, client_id), -- idempotent offline sync
  foreign key (program_session_id, user_id) references public.program_sessions (id, user_id)
);

create table public.set_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  workout_log_id uuid not null,
  prescription_id uuid,
  set_index smallint not null,
  load_kg numeric(6, 2),
  reps smallint,
  rpe numeric(3, 1) check (rpe between 1 and 10),
  completed_at timestamptz,
  client_id uuid not null,
  unique (user_id, client_id),
  foreign key (workout_log_id, user_id) references public.workout_logs (id, user_id) on delete cascade,
  foreign key (prescription_id, user_id) references public.prescriptions (id, user_id)
);

create table public.readiness_daily (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  date date not null,
  hrv_sdnn_ms numeric(6, 1),
  rhr_bpm numeric(5, 1),
  sleep_total_min int,
  sleep_deep_min int,
  sleep_rem_min int,
  rpe_trend numeric(4, 2),
  z_hrv numeric(6, 3),
  z_sleep numeric(6, 3),
  z_rpe numeric(6, 3),
  rf numeric(6, 3),
  deload_triggered boolean not null default false,
  primary key (user_id, date)
);

-- Raw HealthKit samples NSOD needs (data minimisation); kept 400 days.
create table public.health_samples (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type text not null,
  value numeric not null,
  unit text not null,
  start_at timestamptz not null,
  end_at timestamptz not null,
  hk_uuid uuid not null,
  unique (user_id, hk_uuid)
);
create index on public.health_samples (user_id, type, start_at desc);
