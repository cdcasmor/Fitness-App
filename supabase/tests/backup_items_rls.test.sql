-- Gate 3 RLS test for D-53 backup_items: user B cannot read, change or forge user A's backup.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(5);

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-00000000020a', 'backup-a@example.com'),
  ('00000000-0000-4000-8000-00000000020b', 'backup-b@example.com');

insert into public.backup_items (user_id, kind, client_id, payload)
values ('00000000-0000-4000-8000-00000000020a', 'workout', 'log-1', '{"label":"Upper A"}');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000020a","role":"authenticated"}', true);
select is((select count(*) from public.backup_items where client_id = 'log-1'), 1::bigint, 'user A reads own backup');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000020b","role":"authenticated"}', true);
select is((select count(*) from public.backup_items where client_id = 'log-1'), 0::bigint, 'user B cannot read user A backup');

update public.backup_items set deleted = true where client_id = 'log-1';
delete from public.backup_items where client_id = 'log-1';
reset role;
select is((select count(*) from public.backup_items where client_id = 'log-1' and not deleted), 1::bigint,
  'user B cannot change or delete user A backup');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000020b","role":"authenticated"}', true);
select throws_ok(
  $$insert into public.backup_items (user_id, kind, client_id, payload)
    values ('00000000-0000-4000-8000-00000000020a', 'food', 'forged', '{}')$$,
  '42501', null, 'user B cannot insert a backup row for user A'
);
select throws_ok(
  $$insert into public.backup_items (kind, client_id, payload) values ('secrets', 'x', '{}')$$,
  '23514', null, 'unknown kinds are rejected'
);

select * from finish();
rollback;
