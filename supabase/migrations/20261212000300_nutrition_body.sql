-- Nutrition, body composition, media and check-ins (docs/04_DATA_MODEL.md).

create table public.nutrition_targets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  effective_from date not null,
  kcal int not null check (kcal > 0),
  protein_g int not null,
  carbs_g int not null,
  fat_g int not null,
  reason text,
  unique (user_id, effective_from)
);

-- User-confirmed entries only.
create table public.food_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  logged_at timestamptz not null default now(),
  source text not null check (source in ('photo', 'text', 'manual')),
  items jsonb not null default '[]'::jsonb,
  kcal int not null,
  protein_g numeric(6, 1) not null default 0,
  carbs_g numeric(6, 1) not null default 0,
  fat_g numeric(6, 1) not null default 0,
  ai_confidence numeric(4, 3),
  photo_path text
);
create index on public.food_logs (user_id, logged_at desc);

-- Daily sums vs the target in force that day, with days in the user's own time zone
-- (profiles.timezone). security_invoker => the caller's RLS applies to every table read.
create view public.nutrition_daily with (security_invoker = true) as
with days as (
  select f.*, (f.logged_at at time zone p.timezone)::date as day
  from public.food_logs f
  join public.profiles p on p.id = f.user_id
)
select
  d.user_id,
  d.day as date,
  sum(d.kcal) as kcal,
  sum(d.protein_g) as protein_g,
  sum(d.carbs_g) as carbs_g,
  sum(d.fat_g) as fat_g,
  t.kcal as target_kcal,
  coalesce(abs(sum(d.kcal) - t.kcal) <= 0.1 * t.kcal, false) as within_10pct
from days d
left join lateral (
  select nt.kcal from public.nutrition_targets nt
  where nt.user_id = d.user_id and nt.effective_from <= d.day
  order by nt.effective_from desc limit 1
) t on true
group by d.user_id, d.day, t.kcal;

create table public.body_comp (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  measured_at timestamptz not null default now(),
  modality text not null check (modality in ('ai_photo', 'scan', 'manual')),
  bf_pct_raw numeric(4, 1),
  bf_pct_smoothed numeric(4, 1),
  weight_kg numeric(5, 2),
  lean_mass_kg numeric(5, 2),
  confidence numeric(4, 3),
  notes text,
  unique (id, user_id)
);

create table public.media (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind text not null check (kind in ('bodycomp_front', 'side', 'back', 'goal', 'food')),
  storage_path text not null,
  created_at timestamptz not null default now()
);

create table public.checkins (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  due_at timestamptz not null,
  status text not null default 'due' check (status in ('due', 'deferred', 'submitted', 'missed')),
  deferred_until timestamptz,
  body_comp_id uuid,
  foreign key (body_comp_id, user_id) references public.body_comp (id, user_id)
);
