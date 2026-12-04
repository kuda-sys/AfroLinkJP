-- v0.22 Nearby Discovery: additive function replacement; requires v0.17 and v0.21.
begin;
create or replace function public.afrolink_set_nearby_enabled(p_enabled boolean)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
declare v_uid uuid := auth.uid();
begin
  if not public.afj_active_member() then raise exception 'Authentication required'; end if;
  insert into public.user_settings(user_id, nearby_enabled, updated_at)
  values (v_uid, p_enabled, now())
  on conflict (user_id) do update
    set nearby_enabled = excluded.nearby_enabled, updated_at = now();
  if not p_enabled then
    delete from public.member_private_locations where user_id = v_uid;
  end if;
  return true;
end;
$$;
revoke all on function public.afrolink_set_nearby_enabled(boolean) from public, anon;
grant execute on function public.afrolink_set_nearby_enabled(boolean) to authenticated;

-- Update the caller's location only. A server-side 55-second throttle limits
-- repeated probing and excessive writes. The client never receives another
-- member's coordinates.
create or replace function public.afrolink_update_my_location(p_latitude double precision, p_longitude double precision)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
declare v_uid uuid := auth.uid(); v_enabled boolean; v_last timestamptz;
begin
  if not public.afj_active_member() then raise exception 'Authentication required'; end if;
  if p_latitude is null or p_longitude is null or p_latitude not between -90 and 90 or p_longitude not between -180 and 180 then
    raise exception 'Invalid coordinates';
  end if;
  select coalesce(nearby_enabled,false) into v_enabled
    from public.user_settings where user_id = v_uid for update;
  if not coalesce(v_enabled,false) then raise exception 'Nearby Discovery is disabled'; end if;
  select updated_at into v_last from public.member_private_locations where user_id = v_uid;
  if v_last is not null and v_last > now() - interval '55 seconds' then return false; end if;
  insert into public.member_private_locations(user_id, location, updated_at)
  values (v_uid, extensions.st_setsrid(extensions.st_makepoint(p_longitude,p_latitude),4326)::extensions.geography, now())
  on conflict (user_id) do update set
    location = excluded.location,
    updated_at = excluded.updated_at;
  return true;
end;
$$;
revoke all on function public.afrolink_update_my_location(double precision,double precision) from public, anon;
grant execute on function public.afrolink_update_my_location(double precision,double precision) to authenticated;


create or replace function public.afrolink_nearby_members()
returns table (
  member_id uuid,
  display_name text,
  country_of_origin text,
  prefecture text,
  avatar_url text,
  distance_band text
)
language plpgsql
security definer
set search_path = public, extensions
as $$
declare v_uid uuid := auth.uid(); v_origin extensions.geography(point,4326);
begin
  if not public.afj_active_member() then raise exception 'Authentication required'; end if;
  if not exists (select 1 from public.user_settings s where s.user_id=v_uid and s.nearby_enabled=true) then
    return;
  end if;
  select l.location into v_origin
    from public.member_private_locations l
    where l.user_id=v_uid and l.updated_at > now()-interval '5 minutes';
  if v_origin is null then return; end if;
  return query
  with eligible as (
    select p.id, p.display_name, p.country_of_origin, p.prefecture, p.avatar_url,
      extensions.st_distance(l.location,v_origin) as metres,
      (select count(*) from unnest(coalesce(p.interests,'{}'::text[])) interest
       where interest = any(coalesce(me.interests,'{}'::text[]))) as shared_interests
    from public.member_private_locations l
    join public.user_settings s on s.user_id=l.user_id and s.nearby_enabled=true
    join public.profiles p on p.id=l.user_id
    join public.profiles me on me.id=v_uid
    where l.user_id<>v_uid
      and not exists(select 1 from public.afj_member_holds h where h.user_id=l.user_id)
      and exists(select 1 from auth.users u where u.id=l.user_id and u.email_confirmed_at is not null)
      and l.updated_at > now()-interval '5 minutes'
      and coalesce(s.private_account,false)=false
      and extensions.st_dwithin(l.location,v_origin,100000)
  ), bands as (
    select e.*,
      case when metres < 2000 then 1 when metres < 5000 then 2 when metres < 10000 then 3 when metres < 25000 then 4 when metres < 50000 then 5 else 6 end as band_order,
      case when metres < 2000 then 'Within 2 km' when metres < 5000 then '2–5 km' when metres < 10000 then '5–10 km' when metres < 25000 then '10–25 km' when metres < 50000 then '25–50 km' else '50–100 km' end as band_label
    from eligible e
  )
  select b.id,b.display_name,b.country_of_origin,b.prefecture,b.avatar_url,b.band_label
  from bands b
  order by b.band_order, b.shared_interests desc, b.id
  limit 30;
end;
$$;
revoke all on function public.afrolink_nearby_members() from public, anon;
grant execute on function public.afrolink_nearby_members() to authenticated;
-- One newest gallery photo per eligible dating profile, with existing RLS enforced.
create or replace function public.afj_dating_card_previews(p_ids uuid[])
returns table(dating_id uuid,media_path text)
language sql stable security invoker set search_path='' as $$
 select distinct on (g.dating_id) g.dating_id,g.media_path
 from public.afj_dating_gallery g
 where cardinality(p_ids) between 1 and 60 and g.dating_id=any(p_ids)
 and g.media_type='image' and public.afj_dating_can_view(g.dating_id)
 order by g.dating_id,g.created_at desc,g.id desc
$$;
revoke all on function public.afj_dating_card_previews(uuid[]) from public,anon;
grant execute on function public.afj_dating_card_previews(uuid[]) to authenticated;
commit;
