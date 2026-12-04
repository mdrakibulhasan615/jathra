-- T-008 M1 core: profiles, place_statuses, sync trigger, sign-up trigger.
-- Plain Postgres for hosted Supabase. Access rules are in _m1_access.sql.

create schema if not exists private;
revoke all on schema private from public;

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text unique check (username ~ '^[a-z0-9_]{3,30}$'),
  home_country text check (home_country ~ '^[A-Z]{3}$'),
  profile_visibility text not null default 'friends' check (profile_visibility in ('friends', 'link')),
  created_at timestamptz not null default now()
);

create table public.place_statuses (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  country_id text not null check (country_id ~ '^[A-Z]{3}$'),
  status text not null check (status in ('been', 'lived', 'wishlist')),
  year int check (year between 1900 and 2200),
  visit_count int check (visit_count >= 0),
  notes text check (char_length(notes) <= 20000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(), -- client clock
  deleted_at timestamptz,
  server_updated_at timestamptz not null default clock_timestamp(),
  primary key (user_id, id),
  check (id = 'place:' || country_id)
);

-- Sync rule: newer updated_at wins, older or equal is dropped, future clock clamped.
create function private.place_statuses_sync() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.updated_at > now() + interval '10 minutes' then
    new.updated_at := now() + interval '10 minutes';
  end if;
  if tg_op = 'UPDATE' and new.updated_at <= old.updated_at then
    return null; -- older write: skip without an error
  end if;
  new.server_updated_at := clock_timestamp();
  return new;
end;
$$;

create trigger place_statuses_sync
before insert or update on public.place_statuses
for each row execute function private.place_statuses_sync();

-- One profile per new auth user.
create function private.handle_new_user() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id) on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function private.handle_new_user();

-- Users made before this migration get a profile too.
insert into public.profiles (id) select id from auth.users on conflict do nothing;

revoke all on function private.place_statuses_sync() from public;
revoke all on function private.handle_new_user() from public;
