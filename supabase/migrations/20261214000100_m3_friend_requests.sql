-- T-046 M3: friend requests by username. Additive only: no data change.

-- 'link' visibility closes: only the owner and accepted friends see a profile. Stored values stay.
create or replace function private.can_view_profile(viewer uuid, owner uuid) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when viewer is null or owner is null then false
    when viewer = owner then true
    when exists (
      select 1 from public.blocks b
      where (b.blocker_id = owner and b.blocked_id = viewer)
         or (b.blocker_id = viewer and b.blocked_id = owner)
    ) then false
    else exists (
      select 1 from public.friendships f
      where f.status = 'accepted'
        and ((f.requester_id = owner and f.addressee_id = viewer)
          or (f.requester_id = viewer and f.addressee_id = owner))
    )
  end
$$;

revoke update (profile_visibility) on public.profiles from authenticated;

-- A client cannot clear a username: the user would leave friend lists but keep friend access.
-- Not security definer: current_user must be the role that runs the update.
create function private.profiles_username_keep() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user = 'authenticated' then
    raise exception 'username_required';
  end if;
  return new;
end;
$$;
revoke all on function private.profiles_username_keep() from public;

create trigger profiles_username_keep
before update of username on public.profiles
for each row when (old.username is not null and new.username is null)
execute function private.profiles_username_keep();

-- One row per new request. It stays after a cancel, so the daily limit holds.
create table private.friend_request_log (
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);
create index friend_request_log_user on private.friend_request_log (user_id, created_at);
revoke all on private.friend_request_log from public, anon, authenticated;

create function private.friend_ready(uid uuid) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p where p.id = uid and p.age_confirmed_at is not null and p.username is not null
  )
$$;

create function private.is_blocked(a uuid, b uuid) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.blocks k
    where (k.blocker_id = a and k.blocked_id = b) or (k.blocker_id = b and k.blocked_id = a)
  )
$$;

revoke all on function private.friend_ready(uuid), private.is_blocked(uuid, uuid) from public;

-- The only client paths that write friendships (clients keep select on own rows only).
create function public.send_friend_request(target_username text) returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  mine public.profiles;
  them uuid;
  f public.friendships;
begin
  select * into mine from public.profiles p where p.id = me;
  if mine.age_confirmed_at is null then
    raise exception 'age_not_confirmed';
  end if;
  if mine.username is null then
    raise exception 'username_required';
  end if;
  if target_username = mine.username then
    raise exception 'cannot_add_self';
  end if;
  select p.id into them from public.profiles p where p.username = target_username;
  -- One answer for unknown, not ready and blocked: a caller cannot probe for a block.
  if them is null or not private.friend_ready(them) or private.is_blocked(me, them) then
    raise exception 'user_not_found';
  end if;

  -- Caller lock: parallel sends cannot pass the limit. Pair lock: A->B and B->A make one row.
  perform pg_advisory_xact_lock(hashtextextended('friend_send:' || me::text, 0));
  perform pg_advisory_xact_lock(hashtextextended('friend_pair:' || least(me, them)::text || greatest(me, them)::text, 0));

  select * into f from public.friendships s
  where (s.requester_id = me and s.addressee_id = them) or (s.requester_id = them and s.addressee_id = me)
  for update; -- a parallel cancel cannot slip between this read and the accept below
  if found then
    if f.status = 'accepted' then
      return 'friend';
    end if;
    if f.requester_id = me then
      return 'outgoing';
    end if;
    update public.friendships s set status = 'accepted' where s.requester_id = them and s.addressee_id = me;
    return 'friend';
  end if;

  delete from private.friend_request_log l where l.user_id = me and l.created_at <= now() - interval '24 hours';
  if (select count(*) from private.friend_request_log l where l.user_id = me) >= 20 then
    raise exception 'request_limit_daily';
  end if;
  insert into public.friendships (requester_id, addressee_id) values (me, them);
  insert into private.friend_request_log (user_id) values (me);
  return 'outgoing';
end;
$$;

create function public.accept_friend_request(requester uuid) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.friendships f set status = 'accepted'
  where f.requester_id = accept_friend_request.requester and f.addressee_id = auth.uid() and f.status = 'pending'
    and not private.is_blocked(f.requester_id, f.addressee_id);
  if not found then
    raise exception 'request_not_found';
  end if;
end;
$$;

-- Decline, cancel and remove. No row is not an error.
create function public.remove_friend(other uuid) returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.friendships f
  where (f.requester_id = auth.uid() and f.addressee_id = other)
     or (f.requester_id = other and f.addressee_id = auth.uid())
$$;

create function public.list_friends() returns table (user_id uuid, username text, state text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.username::text,
    case when f.status = 'accepted' then 'friend' when f.requester_id = auth.uid() then 'outgoing' else 'incoming' end
  from public.friendships f
  join public.profiles p
    on p.id = case when f.requester_id = auth.uid() then f.addressee_id else f.requester_id end
  where auth.uid() in (f.requester_id, f.addressee_id)
    and p.username is not null
    and not private.is_blocked(f.requester_id, f.addressee_id)
  order by p.username
$$;

revoke all on function public.send_friend_request(text), public.accept_friend_request(uuid),
  public.remove_friend(uuid), public.list_friends() from public, anon;
grant execute on function public.send_friend_request(text), public.accept_friend_request(uuid),
  public.remove_friend(uuid), public.list_friends() to authenticated;
