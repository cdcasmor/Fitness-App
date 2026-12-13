-- Gate 3 RLS test for N2 private user_media bucket, body_comp, and media rows.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(6);

-- 1. user_media bucket MUST remain private (public = false).
select is(
  (select public from storage.buckets where id = 'user_media'),
  false,
  'user_media bucket is private'
);

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-00000000020a', 'media-a@example.com'),
  ('00000000-0000-4000-8000-00000000020b', 'media-b@example.com');

insert into public.body_comp (id, user_id, modality, bf_pct_raw, bf_pct_smoothed, weight_kg, lean_mass_kg)
values (
  '00000000-0000-4000-8000-0000000002b1',
  '00000000-0000-4000-8000-00000000020a',
  'scan',
  16.8,
  16.8,
  82.4,
  68.6
);

insert into public.media (user_id, kind, storage_path, body_comp_id) values
  ('00000000-0000-4000-8000-00000000020a', 'scan', '00000000-0000-4000-8000-00000000020a/scans/test.jpg', '00000000-0000-4000-8000-0000000002b1'),
  ('00000000-0000-4000-8000-00000000020a', 'food', '00000000-0000-4000-8000-00000000020a/food/meal.jpg', null);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000020a","role":"authenticated"}', true);
select is((select count(*) from public.body_comp where id = '00000000-0000-4000-8000-0000000002b1'), 1::bigint, 'user A reads own body_comp row');
select is((select count(*) from public.media where kind in ('scan', 'food')), 2::bigint, 'user A reads own scan and food media rows');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000020b","role":"authenticated"}', true);
select is((select count(*) from public.body_comp where id = '00000000-0000-4000-8000-0000000002b1'), 0::bigint, 'user B cannot read user A body_comp');
select is((select count(*) from public.media where storage_path like '00000000-0000-4000-8000-00000000020a/%'), 0::bigint, 'user B cannot read user A media');

delete from public.media where storage_path like '00000000-0000-4000-8000-00000000020a/%';
reset role;
select is((select count(*) from public.media where storage_path like '00000000-0000-4000-8000-00000000020a/%'), 2::bigint, 'user B cannot delete user A media');

select * from finish();
rollback;
