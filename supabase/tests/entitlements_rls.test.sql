-- Gate 3 RLS test for D-58: users read only their own grants, can't grant themselves Premium,
-- can't write AI cost rows, and can't call the budget function.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(5);

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-00000000030a', 'grant-a@example.com'),
  ('00000000-0000-4000-8000-00000000030b', 'grant-b@example.com');
insert into public.entitlement_grants (user_id, tier, reason)
values ('00000000-0000-4000-8000-00000000030a', 'tester', 'test-grant');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000030a","role":"authenticated"}', true);
select is((select count(*) from public.entitlement_grants), 1::bigint, 'user A sees own grant');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000030b","role":"authenticated"}', true);
select is((select count(*) from public.entitlement_grants), 0::bigint, 'user B cannot see user A grant');
select throws_ok(
  $$insert into public.entitlement_grants (user_id, tier) values ('00000000-0000-4000-8000-00000000030b', 'tester')$$,
  '42501', null, 'user B cannot grant themselves a tier'
);
select throws_ok(
  $$insert into public.ai_calls (user_id, feature, model, status) values ('00000000-0000-4000-8000-00000000030b', 'food', 'x', 'ok')$$,
  '42501', null, 'users cannot write AI cost rows'
);
select throws_ok(
  $$select public.ai_budget_state('00000000-0000-4000-8000-00000000030a')$$,
  '42501', null, 'users cannot read anyone''s budget state'
);

select * from finish();
rollback;
