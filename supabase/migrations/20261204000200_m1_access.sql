-- T-008 M1 access: friendships, blocks (inert in M1, no client writes), can_view_profile, RLS.

create table public.friendships (
  requester_id uuid not null references auth.users (id) on delete cascade,
  addressee_id uuid not null references auth.users (id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted')),
  created_at timestamptz not null default now(),
  primary key (requester_id, addressee_id),
  check (requester_id <> addressee_id)
);

create table public.blocks (
  blocker_id uuid not null references auth.users (id) on delete cascade,
  blocked_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

-- Owner always. Never if a block exists either way. Else accepted friend, or any signed-in user on 'link'.
create function private.can_view_profile(viewer uuid, owner uuid) returns boolean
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
    ) or exists (
      select 1 from public.profiles p where p.id = owner and p.profile_visibility = 'link'
    )
  end
$$;

revoke all on function private.can_view_profile(uuid, uuid) from public;
grant usage on schema private to authenticated;
grant execute on function private.can_view_profile(uuid, uuid) to authenticated;

-- RLS on every public table.
alter table public.profiles enable row level security;
alter table public.place_statuses enable row level security;
alter table public.friendships enable row level security;
alter table public.blocks enable row level security;

-- Grants: nothing for anon; only what each policy needs for authenticated.
revoke all on public.profiles, public.place_statuses, public.friendships, public.blocks from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (username, home_country, profile_visibility) on public.profiles to authenticated;
grant select, insert, update, delete on public.place_statuses to authenticated;
grant select on public.friendships, public.blocks to authenticated;

create policy profiles_select on public.profiles for select to authenticated
  using (id = (select auth.uid()) or private.can_view_profile((select auth.uid()), id));
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- SAFE-01: places are owner only.
create policy place_statuses_select_own on public.place_statuses for select to authenticated
  using (user_id = (select auth.uid()));
create policy place_statuses_insert_own on public.place_statuses for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy place_statuses_update_own on public.place_statuses for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy place_statuses_delete_own on public.place_statuses for delete to authenticated
  using (user_id = (select auth.uid()));

create policy friendships_select_own on public.friendships for select to authenticated
  using ((select auth.uid()) in (requester_id, addressee_id));
create policy blocks_select_own on public.blocks for select to authenticated
  using (blocker_id = (select auth.uid()));
