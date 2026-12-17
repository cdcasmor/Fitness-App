-- Full cloud backup (D-53): one JSON payload per local item so a reinstall, a new phone
-- or a sign-out never loses sets, food, the program or body-comp readings.
-- LOCKED "own rows" RLS; payloads are capped so one row can never grow without bound.

create table public.backup_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind text not null check (kind in ('workout', 'food', 'program', 'bodycomp', 'settings')),
  client_id text not null check (char_length(client_id) between 1 and 120),
  payload jsonb not null check (pg_column_size(payload) <= 524288),
  deleted boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (user_id, kind, client_id)
);

create index on public.backup_items (user_id, kind, updated_at desc);

alter table public.backup_items enable row level security;

create policy "own rows" on public.backup_items
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
