-- T-012 M1 private photos (PHO-01..PHO-06, D8): owner-only rows, plan-limit trigger, private bucket, storage.objects policies.
-- RLS on storage.objects is already on in Supabase: do not alter it here.
create table public.photos (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  place_id text not null check (place_id ~ '^place:[A-Z]{3}$'),
  path text not null, thumb_path text not null,
  bytes int not null, thumb_bytes int not null, width int not null, height int not null,
  caption text check (char_length(caption) <= 500),
  visibility text not null default 'private' check (visibility = 'private'),
  created_at timestamptz not null default now(),
  check (path = user_id::text || '/' || id::text || '.jpg'),
  check (thumb_path = user_id::text || '/' || id::text || '_t.jpg')
);
alter table public.photos enable row level security;
revoke all on public.photos from anon, authenticated;
grant select, insert, delete on public.photos to authenticated;
create policy photos_select on public.photos for select to authenticated using (user_id = (select auth.uid()));
create policy photos_insert on public.photos for insert to authenticated with check (user_id = (select auth.uid()));
-- Row delete only after its objects are gone (else orphaned objects bypass the storage limit).
create policy photos_delete on public.photos for delete to authenticated using (user_id = (select auth.uid())
  and not exists (select 1 from storage.objects o where o.bucket_id = 'photos' and o.name in (photos.path, photos.thumb_path)));
create function private.photos_limit() returns trigger language plpgsql security definer set search_path = '' as $$
declare l public.plan_limits; n int;
begin
  perform pg_advisory_xact_lock(hashtext(new.user_id::text));
  select pl.* into l from public.plan_limits pl where pl.plan = coalesce(
    (select e.plan from public.entitlements e where e.user_id = new.user_id and (e.expires_at is null or e.expires_at > now())), 'free');
  if new.bytes > l.max_photo_bytes then raise exception 'photo_too_large' using hint = l.max_photo_bytes::text; end if;
  select count(*) into n from public.photos p where p.user_id = new.user_id;
  if n >= l.photos_total then raise exception 'photo_limit_total' using hint = l.photos_total::text; end if;
  select count(*) into n from public.photos p where p.user_id = new.user_id and p.place_id = new.place_id;
  if n >= l.photos_per_place then raise exception 'photo_limit_place' using hint = l.photos_per_place::text; end if;
  return new;
end $$;
create trigger photos_limit before insert on public.photos for each row execute function private.photos_limit();
-- Bucket size cap = storage guard; keep it in step with plan_limits.max_photo_bytes (409600).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', false, 409600, array['image/jpeg'])
on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;
create policy photos_obj_select on storage.objects for select to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy photos_obj_delete on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy photos_obj_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'photos' and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (select 1 from public.photos p where p.user_id = (select auth.uid()) and name in (p.path, p.thumb_path)));
