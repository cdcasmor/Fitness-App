-- RLS for every user-owned table: the LOCKED "own rows" template (docs/04_DATA_MODEL.md).
-- profiles and exercises have their policies in the core migration.

do $$
declare t text;
begin
  foreach t in array array[
    'one_rep_maxes', 'programs', 'program_sessions', 'prescriptions',
    'workout_logs', 'set_logs', 'readiness_daily', 'health_samples',
    'nutrition_targets', 'food_logs', 'body_comp', 'media', 'checkins', 'refine_requests'
  ] loop
    execute format('alter table public.%I enable row level security', t);
    execute format(
      'create policy "own rows" on public.%I for all to authenticated '
      'using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id)', t);
  end loop;
end $$;

-- Server-written tables: read-only for the owner. Without an insert/update policy,
-- a user cannot grant themselves a subscription or rewrite their AI cost history.
alter table public.ai_calls enable row level security;
create policy "own rows read" on public.ai_calls for select to authenticated
  using ((select auth.uid()) = user_id);

alter table public.subscriptions enable row level security;
create policy "own rows read" on public.subscriptions for select to authenticated
  using ((select auth.uid()) = user_id);
