-- T-050 M3: share photos with friends. Additive only: existing photos stay private.

alter table public.photos drop constraint photos_visibility_check,
  add constraint photos_visibility_check check (visibility in ('private', 'friends'));
create index photos_path on public.photos (path);
create index photos_thumb_path on public.photos (thumb_path);

-- The owner changes visibility only; no other column has an update grant.
grant update (visibility) on public.photos to authenticated;
create policy photos_update on public.photos for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- THE rule for one photo, rows and files. Hide map / hide summits also hide the photos.
create function private.photo_visible(viewer uuid, owner uuid, place_id text, visibility text) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(viewer = owner or (
    visibility = 'friends'
    and private.can_view_profile(viewer, owner)
    and not exists (select 1 from public.profiles p where p.id = owner
      and ((p.hide_map and place_id like 'place:%') or (p.hide_summits and place_id like 'peak:%')))
  ), false)
$$;

create function private.photo_object_visible(viewer uuid, name text) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.photos p
    where (p.path = name or p.thumb_path = name)
      and private.photo_visible(viewer, p.user_id, p.place_id, p.visibility)
  )
$$;

revoke all on function private.photo_visible(uuid, uuid, text, text), private.photo_object_visible(uuid, text) from public;
grant execute on function private.photo_visible(uuid, uuid, text, text), private.photo_object_visible(uuid, text)
  to authenticated;

-- Added next to the owner-only select policies. Insert and delete stay owner-only.
create policy photos_select_friend on public.photos for select to authenticated
  using (private.photo_visible((select auth.uid()), user_id, place_id, visibility));
create policy photos_obj_select_friend on storage.objects for select to authenticated
  using (bucket_id = 'photos' and private.photo_object_visible((select auth.uid()), name));

-- Caption filter. Of the exact words only the profanity counts: the others are reserved or removed usernames.
create function private.photos_caption_guard() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Unshare must always work, also when the word list grew after the caption was saved.
  if tg_op = 'UPDATE' then
    if new.visibility = 'private' and new.caption is not distinct from old.caption then
      return new;
    end if;
  end if;
  if exists (
    select 1
    from regexp_split_to_table(replace(lower(new.caption), '_', ''), '[^a-z0-9]+') as t(token)
    join private.blocked_words w
      on case when w.exact then w.word in ('shit', 'rapist') and t.token = w.word
              else strpos(t.token, w.word) > 0 end
  ) then
    raise exception 'caption_blocked';
  end if;
  return new;
end;
$$;
revoke all on function private.photos_caption_guard() from public;

create trigger photos_caption_guard
before insert or update of caption, visibility on public.photos
for each row execute function private.photos_caption_guard();

alter table public.reports drop constraint reports_item_type_check,
  add constraint reports_item_type_check check (item_type in ('user', 'photo'));

-- Like report_user (same lock and limit), but no automatic block.
create function public.report_photo(photo uuid, reason text, note text default null) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  p public.photos;
begin
  if me is null then
    raise exception 'not_signed_in';
  end if;
  select * into p from public.photos x where x.id = report_photo.photo;
  -- Unknown, own and invisible photos give the same error.
  if p.id is null or p.user_id = me
     or not private.photo_visible(me, p.user_id, p.place_id, p.visibility) then
    raise exception 'photo_not_found';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('report:' || me::text, 0));
  if not exists (
    select 1 from public.reports r
    where r.reporter_id = me and r.item_type = 'photo' and r.item_id = p.id::text and r.status = 'open'
  ) then
    if (select count(*) from public.reports r
        where r.reporter_id = me and r.created_at > now() - interval '24 hours') >= 10 then
      raise exception 'report_limit_daily';
    end if;
    insert into public.reports (reporter_id, item_type, item_id, reported_user_id, reported_username, reason, note)
    values (me, 'photo', p.id::text, p.user_id,
      (select x.username from public.profiles x where x.id = p.user_id), report_photo.reason, report_photo.note);
  end if;
end;
$$;
revoke all on function public.report_photo(uuid, text, text) from public, anon, authenticated;
grant execute on function public.report_photo(uuid, text, text) to authenticated;

-- T-047 removal plus 'photo'. The script deletes the two storage objects first. Replace keeps the grants.
create or replace function public.mod_remove_content(item_type text, item_id text) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if mod_remove_content.item_type = 'user' then
    -- The removed name cannot be set again.
    insert into private.blocked_words (word, exact)
    select lower(p.username::text), true from public.profiles p
    where p.id = mod_remove_content.item_id::uuid and p.username is not null
    on conflict do nothing;
    update public.profiles p set username = null where p.id = mod_remove_content.item_id::uuid;
  elsif mod_remove_content.item_type = 'photo' then
    -- A row delete with objects left would orphan the files.
    if exists (
      select 1 from public.photos p
      join storage.objects o on o.bucket_id = 'photos' and o.name in (p.path, p.thumb_path)
      where p.id = mod_remove_content.item_id::uuid
    ) then
      raise exception 'objects_present';
    end if;
    delete from public.photos p where p.id = mod_remove_content.item_id::uuid;
  else
    raise exception 'unknown_item_type';
  end if;
  update public.reports r set status = 'actioned'
  where r.item_type = mod_remove_content.item_type and r.item_id = mod_remove_content.item_id and r.status = 'open';
end;
$$;
