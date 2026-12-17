-- Gate 3 RLS test (docs/04_DATA_MODEL.md): user B cannot read or change user A's rows
-- on any table. Run with `supabase test db` (pgTAP). Fake users and values only.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(18);

-- 1-2. Structure: RLS on every public table; every user_id table has a policy.
select is((select count(*) from pg_tables where schemaname = 'public' and not rowsecurity),
  0::bigint, 'RLS enabled on every public table');
select is((select count(*) from information_schema.columns c
   join pg_tables t on t.schemaname = 'public' and t.tablename = c.table_name
   where c.table_schema = 'public' and c.column_name = 'user_id'
     and not exists (select 1 from pg_policies p
                     where p.schemaname = 'public' and p.tablename = c.table_name)),
  0::bigint, 'every user_id table has a policy');

-- Fixtures: one row per table for user A, inserted as owner (bypasses RLS).
insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-00000000000a', 'athlete-a@example.com'),
  ('00000000-0000-4000-8000-00000000000b', 'athlete-b@example.com');
insert into exercises (id, name) values ('00000000-0000-4000-8000-0000000000e1', 'test-squat');
-- Trigger on auth.users creates profiles automatically; update A's fixture values cleanly.
select ok(exists (select 1 from profiles where id = '00000000-0000-4000-8000-00000000000a'),
  'handle_new_user trigger creates profile for user A');
select ok(exists (select 1 from profiles where id = '00000000-0000-4000-8000-00000000000b'),
  'handle_new_user trigger creates profile for user B');
update profiles set dob = '1990-01-01', timezone = 'UTC'
  where id = '00000000-0000-4000-8000-00000000000a';
insert into one_rep_maxes (user_id, exercise_id, kg, source) values
  ('00000000-0000-4000-8000-00000000000a', '00000000-0000-4000-8000-0000000000e1', 100, 'tested');
insert into programs (id, user_id, name) values
  ('00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-00000000000a', 'test-program');
insert into program_sessions (id, user_id, program_id, week, day_index, label) values
  ('00000000-0000-4000-8000-0000000000a2', '00000000-0000-4000-8000-00000000000a',
   '00000000-0000-4000-8000-0000000000a1', 1, 0, 'Upper A');
insert into prescriptions (id, user_id, program_session_id, block, "order", exercise_id,
  sets, reps_min, reps_max, source) values
  ('00000000-0000-4000-8000-0000000000a3', '00000000-0000-4000-8000-00000000000a',
   '00000000-0000-4000-8000-0000000000a2', 1, 1, '00000000-0000-4000-8000-0000000000e1', 3, 5, 8, 'nsod');
insert into workout_logs (id, user_id, program_session_id, started_at, client_id) values
  ('00000000-0000-4000-8000-0000000000a4', '00000000-0000-4000-8000-00000000000a',
   '00000000-0000-4000-8000-0000000000a2', now(), gen_random_uuid());
insert into set_logs (user_id, workout_log_id, prescription_id, set_index, client_id) values
  ('00000000-0000-4000-8000-00000000000a', '00000000-0000-4000-8000-0000000000a4',
   '00000000-0000-4000-8000-0000000000a3', 1, gen_random_uuid());
insert into readiness_daily (user_id, date) values ('00000000-0000-4000-8000-00000000000a', '2026-01-01');
insert into health_samples (user_id, type, value, unit, start_at, end_at, hk_uuid) values
  ('00000000-0000-4000-8000-00000000000a', 'hrv', 50, 'ms', now(), now(), gen_random_uuid());
insert into nutrition_targets (user_id, effective_from, kcal, protein_g, carbs_g, fat_g) values
  ('00000000-0000-4000-8000-00000000000a', '2026-01-01', 2500, 180, 250, 80);
insert into food_logs (user_id, source, kcal) values ('00000000-0000-4000-8000-00000000000a', 'manual', 600);
insert into backup_items (user_id, kind, client_id, payload) values
  ('00000000-0000-4000-8000-00000000000a', 'workout', 'test-backup-1', '{}');
insert into custom_foods (user_id, client_id, name, kcal) values
  ('00000000-0000-4000-8000-00000000000a', 'test-custom-1', 'Test Shake', 300);
insert into body_comp (id, user_id, modality) values
  ('00000000-0000-4000-8000-0000000000a5', '00000000-0000-4000-8000-00000000000a', 'manual');
insert into media (user_id, kind, storage_path) values
  ('00000000-0000-4000-8000-00000000000a', 'goal', '00000000-0000-4000-8000-00000000000a/goal.jpg');
insert into checkins (user_id, due_at, body_comp_id) values
  ('00000000-0000-4000-8000-00000000000a', now(), '00000000-0000-4000-8000-0000000000a5');
insert into refine_requests (user_id, program_id, text) values
  ('00000000-0000-4000-8000-00000000000a', '00000000-0000-4000-8000-0000000000a1', 'test');
insert into ai_calls (user_id, feature, model, status) values
  ('00000000-0000-4000-8000-00000000000a', 'refine', 'test-model', 'ok');
insert into subscriptions (user_id, product_id, status) values
  ('00000000-0000-4000-8000-00000000000a', 'test-product', 'active');
insert into entitlement_grants (user_id, tier, reason) values
  ('00000000-0000-4000-8000-00000000000a', 'tester', 'test-grant');
insert into storage.objects (bucket_id, name) values
  ('user_media', '00000000-0000-4000-8000-00000000000a/goal.jpg');

-- Lists user tables (plus the nutrition view) where the caller sees no rows / some rows.
create schema rls_test;
create function rls_test.tables_where_visible(want boolean) returns text[] language plpgsql as $$
declare t text; n bigint; out text[] := '{}';
begin
  for t in select c.table_name from information_schema.columns c
           where c.table_schema = 'public' and c.column_name in ('user_id')
           union select 'profiles' order by 1 loop
    if t = 'profiles' then
      execute 'select count(*) from public.profiles where id = ''00000000-0000-4000-8000-00000000000a''' into n;
    else
      execute format('select count(*) from public.%I', t) into n;
    end if;
    if (n > 0) = want then out := out || t; end if;
  end loop;
  return out;
end $$;
grant usage on schema rls_test to authenticated, anon;

-- 3. As A: every table shows A's row (guards against a vacuous pass).
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000000a","role":"authenticated"}', true);
select is(rls_test.tables_where_visible(false), '{}'::text[], 'owner sees own rows in every table');

-- 4-13. As B.
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000000b","role":"authenticated"}', true);
select is(rls_test.tables_where_visible(true), '{}'::text[], 'other user sees no rows in any table');
select is_empty($$ update workout_logs set notes = 'x' returning id $$, 'other user cannot update');
select is_empty($$ delete from programs returning id $$, 'other user cannot delete');
select throws_ok($$ insert into food_logs (user_id, source, kcal)
  values ('00000000-0000-4000-8000-00000000000a', 'manual', 1) $$, '42501', null,
  'other user cannot insert rows as A');
select throws_ok($$ insert into set_logs (workout_log_id, set_index, client_id)
  values ('00000000-0000-4000-8000-0000000000a4', 1, gen_random_uuid()) $$, '23503', null,
  'cannot attach own row to A''s parent');
select throws_ok($$ insert into subscriptions (user_id, product_id, status)
  values ('00000000-0000-4000-8000-00000000000b', 'free-pro', 'active') $$, '42501', null,
  'users cannot grant themselves a subscription');
select throws_ok($$ insert into ai_calls (user_id, feature, model, status)
  values ('00000000-0000-4000-8000-00000000000b', 'x', 'x', 'ok') $$, '42501', null,
  'users cannot write AI cost rows');
select is_empty($$ select name from storage.objects where bucket_id = 'user_media' $$,
  'other user cannot see A''s photos');
select isnt_empty($$ select id from exercises $$, 'exercise catalogue is readable');
select is_empty($$ select * from nutrition_daily $$, 'nutrition view respects RLS');

-- 14-15. Time zone is validated, and food days follow it.
reset role;
select throws_ok($$ update profiles set timezone = 'Mars/Olympus'
  where id = '00000000-0000-4000-8000-00000000000a' $$, '23514', null, 'invalid time zone rejected');
insert into food_logs (user_id, source, kcal, logged_at) values
  ('00000000-0000-4000-8000-00000000000a', 'manual', 100, '2026-01-02 03:00+00');
update profiles set timezone = 'America/Chicago' where id = '00000000-0000-4000-8000-00000000000a';
select ok(exists (select 1 from nutrition_daily
  where user_id = '00000000-0000-4000-8000-00000000000a' and date = '2026-01-01' and kcal >= 100),
  '03:00 UTC on 2 Jan counts as 1 Jan for a Chicago user');

-- 16. Signed-out (anon) sees nothing.
set local role anon;
select is_empty($$ select id from profiles $$, 'anon sees no profiles');

select * from finish();
rollback;
