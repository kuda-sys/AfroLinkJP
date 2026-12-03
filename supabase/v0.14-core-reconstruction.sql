-- Additive staging migration. Apply only after schema.sql, v0.10 and v0.12.
-- Review and test with two authenticated users before production.
begin;
-- Separate anonymous directory policy from authenticated membership helper.
drop policy if exists communities_directory_read on public.communities;
drop policy if exists communities_directory_anon on public.communities;
drop policy if exists communities_directory_authenticated on public.communities;
create policy communities_directory_anon on public.communities for select to anon
  using (privacy='public' or discoverable=true);
create policy communities_directory_authenticated on public.communities for select to authenticated
  using (privacy='public' or discoverable=true or public.is_community_member(id));
-- Apply timestamps after insert RLS has checked the client-supplied null timestamp.
create or replace function public.afrolink_stamp_approved_membership()
returns trigger language plpgsql security definer set search_path='' as $$
begin
  if new.status='approved' and new.approved_at is null then
    update public.community_members set approved_at=now()
      where community_id=new.community_id and user_id=new.user_id and approved_at is null;
  end if;
  return null;
end; $$;
revoke all on function public.afrolink_stamp_approved_membership() from public,anon,authenticated;
drop trigger if exists afrolink_stamp_approved_membership on public.community_members;
create trigger afrolink_stamp_approved_membership after insert or update on public.community_members
for each row execute function public.afrolink_stamp_approved_membership();
-- Expose only caller's status, never coordinates, to distinguish empty search cases.
create or replace function public.afrolink_my_nearby_status()
returns text language plpgsql stable security definer set search_path='' as $$
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if not exists(select 1 from public.user_settings where user_id=auth.uid() and nearby_enabled) then return 'disabled'; end if;
  if exists(select 1 from public.member_private_locations where user_id=auth.uid() and updated_at>now()-interval '24 hours') then return 'ready'; end if;
  return 'location_required';
end; $$;
revoke all on function public.afrolink_my_nearby_status() from public,anon;
grant execute on function public.afrolink_my_nearby_status() to authenticated;
commit;
