-- Gate 3 RLS test for N1 custom_foods: user B cannot read or mutate user A's custom foods.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(4);

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-00000000010a', 'food-a@example.com'),
  ('00000000-0000-4000-8000-00000000010b', 'food-b@example.com');

insert into public.custom_foods (user_id, client_id, name, serving_label, serving_grams, kcal, protein_g, carbs_g, fat_g)
values ('00000000-0000-4000-8000-00000000010a', 'custom-1', 'House Protein Shake', '1 shake', 350, 320, 42, 24, 6);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000010a","role":"authenticated"}', true);
select is((select count(*) from public.custom_foods where client_id = 'custom-1'), 1::bigint, 'user A reads own custom food');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000010b","role":"authenticated"}', true);
select is((select count(*) from public.custom_foods where client_id = 'custom-1'), 0::bigint, 'user B cannot read user A custom food');

delete from public.custom_foods where client_id = 'custom-1';
reset role;
select is((select count(*) from public.custom_foods where client_id = 'custom-1'), 1::bigint, 'user B cannot delete user A custom food');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000010b","role":"authenticated"}', true);
select throws_ok(
  $$insert into public.custom_foods (user_id, client_id, name, kcal) values ('00000000-0000-4000-8000-00000000010a', 'forged', 'Forged', 100)$$,
  '42501',
  null,
  'user B cannot insert custom food for user A'
);

select * from finish();
rollback;
