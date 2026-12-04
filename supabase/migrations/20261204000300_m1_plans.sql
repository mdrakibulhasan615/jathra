-- T-008 M1 plans (D8, D10, ENT-01). The developer switches plans by SQL. T-012 enforces photo limits.

create table public.plan_limits (
  plan text primary key,
  photos_total int not null check (photos_total >= 0),
  photos_per_place int not null check (photos_per_place >= 0),
  max_photo_bytes int not null check (max_photo_bytes > 0)
);

-- Beta seed.
insert into public.plan_limits (plan, photos_total, photos_per_place, max_photo_bytes) values
  ('free', 20, 5, 409600),
  ('premium', 100, 20, 409600);

create table public.entitlements (
  user_id uuid primary key references auth.users (id) on delete cascade,
  plan text not null default 'free' references public.plan_limits (plan),
  expires_at timestamptz,
  source text not null default 'manual' check (source in ('manual')),
  updated_at timestamptz not null default now()
);

alter table public.plan_limits enable row level security;
alter table public.entitlements enable row level security;

revoke all on public.plan_limits, public.entitlements from anon, authenticated;
grant select on public.plan_limits, public.entitlements to authenticated;

create policy plan_limits_select on public.plan_limits for select to authenticated using (true);
create policy entitlements_select_own on public.entitlements for select to authenticated
  using (user_id = (select auth.uid()));
