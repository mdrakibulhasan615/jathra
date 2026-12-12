-- M3 milestone review. Additive only: no data change.

-- T-047 rule plus: no username on either side (e.g. removed by moderation) = not visible. Replace keeps the grants.
create or replace function private.can_view_profile(viewer uuid, owner uuid) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when viewer is null or owner is null then false
    when viewer = owner then true
    when private.is_suspended(viewer) or private.is_suspended(owner) then false
    when private.is_blocked(viewer, owner) then false
    when (select count(*) from public.profiles p where p.id in (viewer, owner) and p.username is not null) < 2 then false
    else exists (
      select 1 from public.friendships f
      where f.status = 'accepted'
        and ((f.requester_id = owner and f.addressee_id = viewer)
          or (f.requester_id = viewer and f.addressee_id = owner))
    )
  end
$$;

-- T-048 export plus age_confirmed_at. Replace keeps the grants.
create or replace function public.export_social() returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'username', (select p.username from public.profiles p where p.id = auth.uid()),
    'age_confirmed_at', (select p.age_confirmed_at from public.profiles p where p.id = auth.uid()),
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
