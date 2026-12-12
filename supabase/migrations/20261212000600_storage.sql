-- Private bucket for body-comp, goal and food photos. Objects live under <user_id>/...
insert into storage.buckets (id, name, public)
values ('user_media', 'user_media', false)
on conflict (id) do nothing;

create policy "own media" on storage.objects for all to authenticated
  using (bucket_id = 'user_media' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'user_media' and (storage.foldername(name))[1] = (select auth.uid())::text);
