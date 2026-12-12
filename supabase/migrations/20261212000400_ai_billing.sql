-- AI audit trail, AI cost log and subscriptions (docs/04_DATA_MODEL.md).

create table public.refine_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  program_id uuid not null,
  text text not null,
  intent jsonb,
  applied_version_id uuid,
  created_at timestamptz not null default now(),
  foreign key (program_id, user_id) references public.programs (id, user_id),
  foreign key (applied_version_id, user_id) references public.programs (id, user_id)
);

-- Written by the Worker with the service role; users may only read their own rows.
create table public.ai_calls (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  feature text not null,
  model text not null,
  input_tokens int not null default 0,
  output_tokens int not null default 0,
  cost_usd numeric(10, 6) not null default 0,
  latency_ms int,
  status text not null,
  created_at timestamptz not null default now()
);
create index on public.ai_calls (user_id, created_at desc);

-- Written only from StoreKit 2 server notifications (service role); users read their own.
create table public.subscriptions (
  user_id uuid primary key references auth.users (id) on delete cascade,
  product_id text not null,
  status text not null,
  expires_at timestamptz
);
