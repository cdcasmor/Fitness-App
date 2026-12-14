-- N1: User-created custom foods synced across devices with LOCKED "own rows" RLS.

create table public.custom_foods (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  client_id text not null,
  name text not null,
  serving_label text not null default '100 g',
  serving_grams numeric(7, 1) not null default 100 check (serving_grams > 0),
  kcal int not null check (kcal >= 0),
  protein_g numeric(6, 1) not null default 0 check (protein_g >= 0),
  carbs_g numeric(6, 1) not null default 0 check (carbs_g >= 0),
  fat_g numeric(6, 1) not null default 0 check (fat_g >= 0),
  updated_at timestamptz not null default now(),
  unique (user_id, client_id)
);

create index on public.custom_foods (user_id, updated_at desc);

alter table public.custom_foods enable row level security;

create policy "own rows" on public.custom_foods
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
