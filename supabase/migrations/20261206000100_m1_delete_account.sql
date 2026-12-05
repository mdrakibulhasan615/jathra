-- T-013 SAFE-04: a signed-in user deletes the own account. Rows go by FK cascade from auth.users.
-- The client removes the own storage objects first (storage rows must go through the Storage API).
create function public.delete_account() returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'not_signed_in';
  end if;
  if exists (select 1 from storage.objects
             where bucket_id = 'photos' and (storage.foldername(name))[1] = uid::text) then
    raise exception 'photo_objects_remain';
  end if;
  delete from auth.users where id = uid;
end;
$$;

revoke all on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;
