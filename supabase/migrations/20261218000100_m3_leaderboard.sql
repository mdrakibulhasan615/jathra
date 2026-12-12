-- T-052 M3: friends leaderboard. Additive only: no data change.

-- Caller and accepted friends. Counts only, never ids of countries or peaks. null = hidden from the caller.
-- A suspended caller gets no rows. Countries: the 197 default, whatever the territory setting.
create function public.leaderboard()
returns table (user_id uuid, username text, countries integer, summits integer)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.username,
    case when p.id = auth.uid() or not p.hide_map then (
      select count(distinct s.country_id)::integer from public.place_statuses s
      where s.user_id = p.id and s.deleted_at is null and s.status in ('been', 'lived')
        -- counts_by_default = false in assets/geo/countries.v1.json.
        and s.country_id not in (
          'ABW', 'AIA', 'ALA', 'ASM', 'ATA', 'ATC', 'ATF', 'BLM', 'BMU',
          'COK', 'CUW', 'CYM', 'CYN', 'ESH', 'FLK', 'FRO', 'GGY', 'GRL',
          'GUM', 'HKG', 'HMD', 'IMN', 'IOA', 'IOT', 'JEY', 'KAS', 'MAC',
          'MAF', 'MNP', 'MSR', 'NCL', 'NFK', 'NIU', 'PCN', 'PRI', 'PYF',
          'SGS', 'SHN', 'SOL', 'SPM', 'SXM', 'TCA', 'VGB', 'VIR', 'WLF')) end,
    case when p.id = auth.uid() or not p.hide_summits then (
      select count(distinct c.peak_id)::integer from public.climbs c
      where c.user_id = p.id and c.deleted_at is null) end
  from (
    select auth.uid() as id
    union
    select case when f.requester_id = auth.uid() then f.addressee_id else f.requester_id end
    from public.friendships f
    where f.status = 'accepted' and auth.uid() in (f.requester_id, f.addressee_id)
  ) m
  join public.profiles p on p.id = m.id
  where p.username is not null
    and private.can_view_profile(auth.uid(), p.id)
    -- can_view_profile lets everyone see their own row, suspended or not.
    and not private.is_suspended(auth.uid())
$$;

revoke all on function public.leaderboard() from public, anon, authenticated;
grant execute on function public.leaderboard() to authenticated;
