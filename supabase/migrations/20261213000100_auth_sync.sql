-- C4 Accounts + Sync: auto-create profile row on auth.users insert and add updated_at for LWW sync.

-- 1. updated_at columns for local-first last-write-wins sync.
alter table public.profiles add column if not exists updated_at timestamptz not null default now();
alter table public.profiles add column if not exists completed_sessions int not null default 0;
alter table public.profiles add column if not exists weight_kg numeric(6, 2);
alter table public.profiles add column if not exists soreness_check boolean not null default true;

alter table public.programs add column if not exists updated_at timestamptz not null default now();
alter table public.program_sessions add column if not exists updated_at timestamptz not null default now();
alter table public.prescriptions add column if not exists updated_at timestamptz not null default now();
alter table public.workout_logs add column if not exists updated_at timestamptz not null default now();
alter table public.set_logs add column if not exists updated_at timestamptz not null default now();

-- 2. Trigger helper to create public.profiles whenever a new auth.users row is created.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, dob, timezone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name', ''),
    '2000-01-01'::date,
    'UTC'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
