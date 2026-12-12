-- T-034 M2: climbs + peak wishlist. Owner-only RLS, same sync rule as place_statuses (T-008).
-- delete_account(): rows go by FK cascade from auth.users.
-- notes: the app counts UTF-16 units <= 2000, which implies code points <= 2000, so char_length here is never stricter.
-- route/partners limits match DriftPeaksRepository.maxRoute / maxPartners.

create table public.climbs (
  user_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  peak_id text not null check (peak_id ~ '^peak:Q[0-9]+$'),
  -- now() is fine in a CHECK: a row valid on insert stays valid later.
  year int not null check (year between 1900 and extract(year from now())::int + 1),
  month int check (month between 1 and 12),
  day int check (day between 1 and 31),
  route text check (char_length(route) <= 200),
  partners text check (char_length(partners) <= 300),
  notes text check (char_length(notes) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(), -- client clock
  deleted_at timestamptz,
  server_updated_at timestamptz not null default clock_timestamp(),
  primary key (user_id, id),
  check (day is null or month is not null)
);

create table public.peak_wishlist (
  user_id uuid not null references auth.users (id) on delete cascade,
  peak_id text not null check (peak_id ~ '^peak:Q[0-9]+$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(), -- client clock
  deleted_at timestamptz,
  server_updated_at timestamptz not null default clock_timestamp(),
  primary key (user_id, peak_id)
);

-- Sync rule: newer updated_at wins, older or equal is dropped, future clock clamped. Same body as place_statuses_sync.
create function private.owner_rows_sync() returns trigger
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
revoke all on function private.owner_rows_sync() from public;

create trigger climbs_sync before insert or update on public.climbs
for each row execute function private.owner_rows_sync();
create trigger peak_wishlist_sync before insert or update on public.peak_wishlist
for each row execute function private.owner_rows_sync();

create index climbs_pull on public.climbs (user_id, server_updated_at);
create index peak_wishlist_pull on public.peak_wishlist (user_id, server_updated_at);

alter table public.climbs enable row level security;
alter table public.peak_wishlist enable row level security;

revoke all on public.climbs, public.peak_wishlist from anon, authenticated;
grant select, insert, update, delete on public.climbs, public.peak_wishlist to authenticated;

create policy climbs_select_own on public.climbs for select to authenticated
  using (user_id = (select auth.uid()));
create policy climbs_insert_own on public.climbs for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy climbs_update_own on public.climbs for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy climbs_delete_own on public.climbs for delete to authenticated
  using (user_id = (select auth.uid()));

create policy peak_wishlist_select_own on public.peak_wishlist for select to authenticated
  using (user_id = (select auth.uid()));
create policy peak_wishlist_insert_own on public.peak_wishlist for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy peak_wishlist_update_own on public.peak_wishlist for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy peak_wishlist_delete_own on public.peak_wishlist for delete to authenticated
  using (user_id = (select auth.uid()));
