-- D-58 tiers and AI cost control (plan W1, W2.1).
-- entitlement_grants: free Premium/tester access granted by the owner. Server-written only:
-- users can read their own grants but never create or change one.

create table public.entitlement_grants (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  tier text not null check (tier in ('premium', 'tester')),
  reason text not null default '' check (char_length(reason) <= 200),
  expires_at timestamptz,
  created_at timestamptz not null default now()
);
create index on public.entitlement_grants (user_id);

alter table public.entitlement_grants enable row level security;
create policy "own rows read" on public.entitlement_grants for select to authenticated
  using ((select auth.uid()) = user_id);

-- Spend queries look at today's rows across all users (global ceiling).
create index if not exists ai_calls_created_at_idx on public.ai_calls (created_at);
create index if not exists ai_calls_user_feature_idx on public.ai_calls (user_id, feature, created_at desc);

-- Everything the Worker needs to decide one AI call, in one round trip. Service role only.
create or replace function public.ai_budget_state(p_user uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'grant_tier', (
      select g.tier from public.entitlement_grants g
      where g.user_id = p_user and (g.expires_at is null or g.expires_at > now())
      order by case g.tier when 'tester' then 0 else 1 end
      limit 1),
    'subscription_active', exists (
      select 1 from public.subscriptions s
      where s.user_id = p_user
        and s.status in ('active', 'grace_period', 'billing_retry')
        and (s.expires_at is null or s.expires_at > now())),
    'month_usd', coalesce((select sum(cost_usd) from public.ai_calls
      where user_id = p_user and created_at >= date_trunc('month', now() at time zone 'utc') at time zone 'utc'), 0),
    'day_usd', coalesce((select sum(cost_usd) from public.ai_calls
      where user_id = p_user and created_at >= date_trunc('day', now() at time zone 'utc') at time zone 'utc'), 0),
    'global_day_usd', coalesce((select sum(cost_usd) from public.ai_calls
      where created_at >= date_trunc('day', now() at time zone 'utc') at time zone 'utc'), 0),
    'food_7d', (select count(*) from public.ai_calls
      where user_id = p_user and feature = 'food' and status = 'ok' and created_at >= now() - interval '7 days'),
    'program_ever', (select count(*) from public.ai_calls
      where user_id = p_user and feature = 'program' and status = 'ok')
  );
$$;

revoke all on function public.ai_budget_state(uuid) from public, anon, authenticated;
grant execute on function public.ai_budget_state(uuid) to service_role;
