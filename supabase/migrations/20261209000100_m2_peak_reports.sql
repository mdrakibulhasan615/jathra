-- T-038 M2: missing-peak requests and error reports (MTN-05). Write-only for users: insert own rows, no read/update/delete.
-- No location column. Limit: 10 reports per user per 24 h (trigger, P0001 report_limit_daily).

create table public.peak_reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type text not null check (type in ('missing', 'error')),
  peak_id text check (peak_id ~ '^peak:Q[0-9]+$'),
  name text not null check (char_length(name) between 1 and 200),
  country text check (char_length(country) <= 100),
  height_m int check (height_m between 1 and 9000),
  note text check (char_length(note) <= 500),
  created_at timestamptz not null default now(),
  check (type <> 'error' or peak_id is not null)
);

alter table public.peak_reports enable row level security;
revoke all on public.peak_reports from anon, authenticated;
grant insert on public.peak_reports to authenticated;
create policy peak_reports_insert_own on public.peak_reports for insert to authenticated
  with check (user_id = (select auth.uid()));

create function private.peak_reports_limit() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  new.created_at := now(); -- clients cannot backdate rows to dodge the limit
  perform pg_advisory_xact_lock(hashtext(new.user_id::text));
  if (select count(*) from public.peak_reports r where r.user_id = new.user_id and r.created_at > now() - interval '24 hours') >= 10 then
    raise exception 'report_limit_daily';
  end if;
  return new;
end $$;
revoke all on function private.peak_reports_limit() from public;
create trigger peak_reports_limit before insert on public.peak_reports for each row execute function private.peak_reports_limit();
