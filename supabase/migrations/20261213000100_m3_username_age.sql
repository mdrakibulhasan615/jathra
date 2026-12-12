-- T-045 M3: age 13 check box and username rules. Additive only.

alter table public.profiles add column age_confirmed_at timestamptz; -- no client update grant

-- The only client path to age_confirmed_at. The first confirmation stays.
create function public.confirm_age() returns void
language sql
security definer
set search_path = ''
as $$
  update public.profiles set age_confirmed_at = coalesce(age_confirmed_at, now()) where id = auth.uid()
$$;

revoke all on function public.confirm_age() from public, anon;
grant execute on function public.confirm_age() to authenticated;

-- exact: the whole name; else a substring, ignoring '_' (T-047 uses these for captions too).
create table private.blocked_words (
  word text primary key check (word ~ '^[a-z0-9]+$'),
  exact boolean not null default false
);
revoke all on private.blocked_words from public, anon, authenticated;

insert into private.blocked_words (word, exact) values
  ('admin', true), ('support', true), ('jathra', true), ('moderator', true),
  ('shit', true), ('rapist', true), -- exact: inside real names ("harshit", "therapist")
  ('fuck', false), ('cunt', false), ('bitch', false), ('whore', false),
  ('pussy', false), ('asshole', false), ('nigger', false), ('nigga', false), ('faggot', false),
  ('porn', false), ('pukimak', false);

-- Definer: clients cannot read the word list. The regex and unique rules stay on the table.
create function private.profiles_username_guard() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.age_confirmed_at is null then
    raise exception 'age_not_confirmed';
  end if;
  if exists (
    select 1 from private.blocked_words w
    where case when w.exact then new.username = w.word
               else strpos(replace(new.username, '_', ''), w.word) > 0 end
  ) then
    raise exception 'username_blocked';
  end if;
  return new;
end;
$$;

revoke all on function private.profiles_username_guard() from public;

create trigger profiles_username_guard
before insert or update of username on public.profiles
for each row when (new.username is not null)
execute function private.profiles_username_guard();
