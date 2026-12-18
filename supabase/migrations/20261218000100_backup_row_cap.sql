-- Audit 18 Dec: cap cloud-backup rows per user. Each payload is already capped at 512 KB; without a row
-- cap one account could fill storage. 100,000 rows is decades of normal use (about 10 food logs a day).
create or replace function public.backup_items_row_cap()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if (select count(*) from public.backup_items b where b.user_id = new.user_id) >= 100000 then
    raise exception 'backup_row_cap' using errcode = 'P0001';
  end if;
  return new;
end;
$$;

create trigger backup_items_row_cap
  before insert on public.backup_items
  for each row execute function public.backup_items_row_cap();
