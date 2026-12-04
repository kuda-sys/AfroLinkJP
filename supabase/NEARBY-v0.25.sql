-- AfroLinkJP v0.25: standard 12-hour Nearby visibility; requires v0.22.
-- Applies to all opted-in members; does not enable location sharing for disabled accounts.
-- No location history is created; the v0.22 location writer is unchanged.
begin;
alter table public.user_settings add column if not exists nearby_extended_visibility boolean not null default true;
alter table public.user_settings alter column nearby_extended_visibility set default true;
update public.user_settings set nearby_extended_visibility=true where nearby_enabled=true and nearby_extended_visibility=false;

create or replace function public.afrolink_set_nearby_enabled(p_enabled boolean)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
declare v_uid uuid := auth.uid();
begin
  if not public.afj_active_member() then raise exception 'Authentication required'; end if;
  insert into public.user_settings(user_id, nearby_enabled, nearby_extended_visibility, updated_at)
  values (v_uid, p_enabled, p_enabled, now())
  on conflict (user_id) do update
    set nearby_enabled = excluded.nearby_enabled,
        nearby_extended_visibility = excluded.nearby_enabled, updated_at = now();
  if not p_enabled then
    delete from public.member_private_locations where user_id = v_uid;
  end if;
  return true;
end;
$$;
revoke all on function public.afrolink_set_nearby_enabled(boolean) from public, anon;
grant execute on function public.afrolink_set_nearby_enabled(boolean) to authenticated;

-- Keep the v0.24 RPC name for compatibility; this controls discovery, not a separate duration.
create or replace function public.afrolink_set_nearby_visibility_v24(p_enabled boolean)
returns boolean language plpgsql security definer set search_path = public, extensions as $$
begin
  if p_enabled is null then raise exception 'Choose whether to enable Nearby Discovery'; end if;
  if not public.afrolink_set_nearby_enabled(p_enabled) then return false; end if;
  update public.user_settings set nearby_extended_visibility=p_enabled, updated_at=now() where user_id=auth.uid();
  return true;
end;
$$;
revoke all on function public.afrolink_set_nearby_visibility_v24(boolean) from public, anon;
grant execute on function public.afrolink_set_nearby_visibility_v24(boolean) to authenticated;

create or replace function public.afrolink_nearby_members_v24()
returns table (
  member_id uuid,
  display_name text,
  country_of_origin text,
  prefecture text,
  avatar_url text,
  distance_band text,
  location_age_minutes integer,
  location_visibility_minutes integer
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
    join public.user_settings own on own.user_id=l.user_id
    where l.user_id=v_uid and l.updated_at > now() - interval '12 hours';
  if v_origin is null then return; end if;
  return query
  with eligible as (
    select p.id, p.display_name, p.country_of_origin, p.prefecture, p.avatar_url,
      extensions.st_distance(l.location,v_origin) as metres,
      greatest(0, floor(extract(epoch from (now()-l.updated_at))/60)::integer) as age_minutes,
      720 as visibility_minutes,
      (select count(*) from unnest(coalesce(p.interests,'{}'::text[])) interest
       where interest = any(coalesce(me.interests,'{}'::text[]))) as shared_interests
    from public.member_private_locations l
    join public.user_settings s on s.user_id=l.user_id and s.nearby_enabled=true
    join public.profiles p on p.id=l.user_id
    join public.profiles me on me.id=v_uid
    where l.user_id<>v_uid
      and not exists(select 1 from public.afj_member_holds h where h.user_id=l.user_id)
      and exists(select 1 from auth.users u where u.id=l.user_id and u.email_confirmed_at is not null)
      and l.updated_at > now() - interval '12 hours'
      and coalesce(s.private_account,false)=false
      and extensions.st_dwithin(l.location,v_origin,100000)
  ), bands as (
    select e.*,
      case when metres < 2000 then 1 when metres < 5000 then 2 when metres < 10000 then 3 when metres < 25000 then 4 when metres < 50000 then 5 else 6 end as band_order,
      case when metres < 2000 then 'Within 2 km' when metres < 5000 then '2–5 km' when metres < 10000 then '5–10 km' when metres < 25000 then '10–25 km' when metres < 50000 then '25–50 km' else '50–100 km' end as band_label
    from eligible e
  )
  select b.id,b.display_name,b.country_of_origin,b.prefecture,b.avatar_url,b.band_label,b.age_minutes,b.visibility_minutes
  from bands b
  order by b.band_order, b.shared_interests desc, b.id
  limit 30;
end;
$$;
revoke all on function public.afrolink_nearby_members_v24() from public, anon;
grant execute on function public.afrolink_nearby_members_v24() to authenticated;
commit;
