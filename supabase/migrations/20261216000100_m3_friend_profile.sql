-- T-048 M3: friend profile and hide switches. Additive only: no data change.

alter table public.profiles
  add column hide_map boolean not null default false,
  add column hide_summits boolean not null default false;
grant update (hide_map, hide_summits) on public.profiles to authenticated; -- own row by RLS

-- Own row only: friends read through security definer rpcs, which return chosen columns.
alter policy profiles_select on public.profiles using (id = (select auth.uid()));

-- Country status and peak ids only: never year, visits, notes, dates, route or partners.
-- null = hidden, [] = none. Every denial gives the same error.
create function public.friend_profile(owner uuid) returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  p public.profiles;
begin
  if private.can_view_profile(auth.uid(), friend_profile.owner) then
    select * into p from public.profiles x where x.id = friend_profile.owner;
  end if;
  if p.id is null then
    raise exception 'profile_not_found';
  end if;
  return jsonb_build_object(
    'username', p.username,
    'countries', case when not p.hide_map then coalesce((
      select jsonb_agg(jsonb_build_object('country_id', s.country_id, 'status', s.status) order by s.country_id)
      from public.place_statuses s where s.user_id = p.id and s.deleted_at is null), '[]'::jsonb) end,
    'summits', case when not p.hide_summits then coalesce((
      select jsonb_agg(distinct c.peak_id)
      from public.climbs c where c.user_id = p.id and c.deleted_at is null), '[]'::jsonb) end,
    'wishlist', case when not p.hide_summits then coalesce((
      select jsonb_agg(w.peak_id order by w.peak_id)
      from public.peak_wishlist w where w.user_id = p.id and w.deleted_at is null), '[]'::jsonb) end
  );
end;
$$;

revoke all on function public.friend_profile(uuid) from public, anon, authenticated;
grant execute on function public.friend_profile(uuid) to authenticated;

-- T-047 export plus the two hide switches. Replace keeps the grants.
create or replace function public.export_social() returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'username', (select p.username from public.profiles p where p.id = auth.uid()),
    'hide_map', (select p.hide_map from public.profiles p where p.id = auth.uid()),
    'hide_summits', (select p.hide_summits from public.profiles p where p.id = auth.uid()),
    'friends', coalesce((select jsonb_agg(jsonb_build_object('username', f.username, 'state', f.state))
      from public.list_friends() f), '[]'::jsonb),
    'blocks', coalesce((select jsonb_agg(jsonb_build_object('username', b.username, 'created_at', b.created_at))
      from public.list_blocked() b), '[]'::jsonb),
    'reports_made', coalesce((select jsonb_agg(jsonb_build_object(
        'item_type', r.item_type, 'reported_username', r.reported_username, 'reason', r.reason,
        'note', r.note, 'created_at', r.created_at) order by r.created_at)
      from public.reports r where r.reporter_id = auth.uid()), '[]'::jsonb),
    'suspended', (select jsonb_build_object('reason', s.reason, 'created_at', s.created_at)
      from private.suspensions s where s.user_id = auth.uid() and s.lifted_at is null)
  )
$$;
