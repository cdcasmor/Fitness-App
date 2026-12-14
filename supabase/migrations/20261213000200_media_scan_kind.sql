-- N2: Allow 'scan' media kind (InBody/DEXA printouts) and optional body_comp_id link on public.media.

alter table public.media
  drop constraint if exists media_kind_check;

alter table public.media
  add constraint media_kind_check
  check (kind in ('bodycomp_front', 'side', 'back', 'goal', 'food', 'scan'));

alter table public.media
  add column if not exists body_comp_id uuid;

alter table public.media
  drop constraint if exists media_body_comp_fk;

alter table public.media
  add constraint media_body_comp_fk
  foreign key (body_comp_id, user_id)
  references public.body_comp (id, user_id)
  on delete set null;

create index if not exists media_user_body_comp_idx
  on public.media (user_id, body_comp_id, created_at desc);
