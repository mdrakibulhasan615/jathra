-- T-047 M3: block, report, suspend, moderation. Additive only: no data change.

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid references auth.users (id) on delete set null,
  item_type text not null check (item_type in ('user')), -- T-050 adds 'photo'
  item_id text not null,
  reported_user_id uuid not null, -- no FK: the report outlives the account
  reported_username text,
  reason text not null check (reason in ('spam', 'harassment', 'inappropriate', 'other')),
  note text check (char_length(note) <= 500),
  status text not null default 'open' check (status in ('open', 'actioned', 'dismissed')),
  created_at timestamptz not null default now()
);
create unique index reports_open_once on public.reports (reporter_id, item_type, item_id) where status = 'open';
alter table public.reports enable row level security; -- no policy: clients have no direct access
revoke all on public.reports from public, anon, authenticated;

create table private.suspensions (
  user_id uuid primary key, -- no FK: the record outlives the account
  username text,
  reason text not null,
  created_at timestamptz not null default now(),
  lifted_at timestamptz
);
revoke all on private.suspensions from public, anon, authenticated;

create function private.is_suspended(uid uuid) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from private.suspensions s where s.user_id = uid and s.lifted_at is null)
$$;
revoke all on function private.is_suspended(uuid) from public;

-- THE rule for every friend-visible read.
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
    else exists (
      select 1 from public.friendships f
      where f.status = 'accepted'
        and ((f.requester_id = owner and f.addressee_id = viewer)
          or (f.requester_id = viewer and f.addressee_id = owner))
    )
  end
$$;

create or replace function private.friend_ready(uid uuid) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p where p.id = uid and p.age_confirmed_at is not null and p.username is not null
  ) and not private.is_suspended(uid)
$$;

create or replace function public.list_friends() returns table (user_id uuid, username text, state text)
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
    and not private.is_suspended(p.id)
  order by p.username
$$;

create function private.friendships_guard() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if private.is_suspended(auth.uid()) then
    raise exception 'account_suspended';
  end if;
  if private.is_suspended(new.requester_id) or private.is_suspended(new.addressee_id)
     -- A send that waited for block_user's pair lock must not add a row.
     or (auth.uid() is not null and private.is_blocked(new.requester_id, new.addressee_id)) then
    raise exception 'request_not_found';
  end if;
  return new;
end;
$$;
revoke all on function private.friendships_guard() from public;

create trigger friendships_guard
before insert or update on public.friendships
for each row execute function private.friendships_guard();

create function public.block_user(other uuid) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not_signed_in';
  end if;
  if other = me then
    raise exception 'cannot_block_self';
  end if;
  -- Same pair lock as send_friend_request.
  perform pg_advisory_xact_lock(hashtextextended('friend_pair:' || least(me, other)::text || greatest(me, other)::text, 0));
  insert into public.blocks (blocker_id, blocked_id) values (me, other) on conflict do nothing;
  delete from public.friendships f
  where (f.requester_id = me and f.addressee_id = other) or (f.requester_id = other and f.addressee_id = me);
end;
$$;

create function public.unblock_user(other uuid) returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.blocks b where b.blocker_id = auth.uid() and b.blocked_id = other
$$;

create function public.list_blocked() returns table (user_id uuid, username text, created_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select b.blocked_id, p.username::text, b.created_at
  from public.blocks b
  left join public.profiles p on p.id = b.blocked_id
  where b.blocker_id = auth.uid()
  order by p.username
$$;

-- Stores the report and blocks the user. An open report of the same item is not stored twice.
create function public.report_user(target uuid, reason text, note text default null) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  them public.profiles;
begin
  if me is null then
    raise exception 'not_signed_in';
  end if;
  if target = me then
    raise exception 'cannot_block_self';
  end if;
  select * into them from public.profiles p where p.id = target;
  if not found then
    raise exception 'user_not_found';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('report:' || me::text, 0));
  if not exists (
    select 1 from public.reports r
    where r.reporter_id = me and r.item_type = 'user' and r.item_id = target::text and r.status = 'open'
  ) then
    if (select count(*) from public.reports r
        where r.reporter_id = me and r.created_at > now() - interval '24 hours') >= 10 then
      raise exception 'report_limit_daily';
    end if;
    insert into public.reports (reporter_id, item_type, item_id, reported_user_id, reported_username, reason, note)
    values (me, 'user', target::text, target, them.username, report_user.reason, report_user.note);
  end if;
  perform public.block_user(target);
end;
$$;

-- The caller's own social data. Never the reports about the caller.
create function public.export_social() returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'username', (select p.username from public.profiles p where p.id = auth.uid()),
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

-- Moderation: service_role only (tool/moderation/mod.mjs on the developer PC).
create function public.mod_list_reports(include_closed boolean default false)
returns table (id uuid, reporter_id uuid, item_type text, item_id text, reported_user_id uuid, reported_username text,
  reason text, note text, status text, created_at timestamptz, open_count_for_user bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select r.id, r.reporter_id, r.item_type, r.item_id, r.reported_user_id, r.reported_username,
    r.reason, r.note, r.status, r.created_at,
    (select count(*) from public.reports o where o.reported_user_id = r.reported_user_id and o.status = 'open')
  from public.reports r
  where include_closed or r.status = 'open'
  order by r.created_at
$$;

create function public.mod_set_report(id uuid, status text) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.reports r set status = mod_set_report.status where r.id = mod_set_report.id;
  if not found then
    raise exception 'report_not_found';
  end if;
end;
$$;

-- A removed username can have '_'. Only exact entries can: substring matching ignores '_'.
alter table private.blocked_words drop constraint blocked_words_word_check,
  add constraint blocked_words_word_check check (word ~ '^[a-z0-9]+$' or (exact and word ~ '^[a-z0-9_]+$'));

create function public.mod_remove_content(item_type text, item_id text) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if mod_remove_content.item_type <> 'user' then
    raise exception 'unknown_item_type';
  end if;
  -- The removed name cannot be set again.
  insert into private.blocked_words (word, exact)
  select lower(p.username::text), true from public.profiles p
  where p.id = mod_remove_content.item_id::uuid and p.username is not null
  on conflict do nothing;
  update public.profiles p set username = null where p.id = mod_remove_content.item_id::uuid;
  update public.reports r set status = 'actioned'
  where r.item_type = mod_remove_content.item_type and r.item_id = mod_remove_content.item_id and r.status = 'open';
end;
$$;

create function public.mod_suspend(uid uuid, reason text) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into private.suspensions (user_id, username, reason)
  select p.id, p.username, mod_suspend.reason from public.profiles p where p.id = uid
  on conflict (user_id) do update
    set username = excluded.username, reason = excluded.reason, created_at = now(), lifted_at = null;
  if not found then
    raise exception 'user_not_found';
  end if;
end;
$$;

create function public.mod_unsuspend(uid uuid) returns void
language sql
security definer
set search_path = ''
as $$
  update private.suspensions s set lifted_at = now() where s.user_id = uid and s.lifted_at is null
$$;

-- Older than 12 months: closed reports, lifted suspensions, and anything about a deleted account.
create function public.mod_purge() returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.reports r
  where r.created_at < now() - interval '12 months'
    and (r.status <> 'open' or not exists (select 1 from auth.users u where u.id = r.reported_user_id));
  delete from private.suspensions s
  where s.lifted_at < now() - interval '12 months'
    or (s.created_at < now() - interval '12 months'
      and not exists (select 1 from auth.users u where u.id = s.user_id));
$$;

revoke all on function public.block_user(uuid), public.unblock_user(uuid), public.list_blocked(),
  public.report_user(uuid, text, text), public.export_social(), public.mod_list_reports(boolean),
  public.mod_set_report(uuid, text), public.mod_remove_content(text, text), public.mod_suspend(uuid, text),
  public.mod_unsuspend(uuid), public.mod_purge() from public, anon, authenticated;
grant execute on function public.block_user(uuid), public.unblock_user(uuid), public.list_blocked(),
  public.report_user(uuid, text, text), public.export_social() to authenticated;
grant execute on function public.mod_list_reports(boolean), public.mod_set_report(uuid, text),
  public.mod_remove_content(text, text), public.mod_suspend(uuid, text), public.mod_unsuspend(uuid),
  public.mod_purge() to service_role;
