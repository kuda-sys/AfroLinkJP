-- AfroLinkJP v0.10 additive migration
-- Adds expiring stories and privacy-protected nearby discovery.
-- Does not replace or rerun the existing Stage 2 schema.

create extension if not exists postgis with schema extensions;

-- Member-controlled Nearby Discovery preference.
alter table public.user_settings
  add column if not exists nearby_enabled boolean not null default false;

-- Private location store. Never expose this table through the Data API.
create table if not exists public.member_private_locations (
  user_id uuid primary key references auth.users(id) on delete cascade,
  location extensions.geography(point, 4326) not null,
  updated_at timestamptz not null default now()
);
create index if not exists member_private_locations_geo_idx
  on public.member_private_locations using gist (location);
create index if not exists member_private_locations_updated_idx
  on public.member_private_locations (updated_at);
alter table public.member_private_locations enable row level security;
revoke all on table public.member_private_locations from anon, authenticated;

-- Enable/disable discovery. Disabling immediately removes the stored location.
create or replace function public.afrolink_set_nearby_enabled(p_enabled boolean)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'Authentication required'; end if;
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

-- Update the caller's location only. A server-side 15-minute throttle limits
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
  if v_uid is null then raise exception 'Authentication required'; end if;
  if p_latitude is null or p_longitude is null or p_latitude not between -90 and 90 or p_longitude not between -180 and 180 then
    raise exception 'Invalid coordinates';
  end if;
  select coalesce(nearby_enabled,false) into v_enabled
    from public.user_settings where user_id = v_uid;
  if not coalesce(v_enabled,false) then raise exception 'Nearby Discovery is disabled'; end if;
  select updated_at into v_last from public.member_private_locations where user_id = v_uid;
  if v_last is not null and v_last > now() - interval '15 minutes' then return false; end if;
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

-- Return only public profile fields and coarse distance bands. Results are
-- ordered by band, shuffled within each band, and capped to reduce probing.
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
  if v_uid is null then raise exception 'Authentication required'; end if;
  if not exists (select 1 from public.user_settings s where s.user_id=v_uid and s.nearby_enabled=true) then
    return;
  end if;
  select l.location into v_origin
    from public.member_private_locations l
    where l.user_id=v_uid and l.updated_at > now()-interval '24 hours';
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
      and l.updated_at > now()-interval '24 hours'
      and coalesce(s.private_account,false)=false
      and extensions.st_dwithin(l.location,v_origin,50000)
  ), bands as (
    select e.*,
      case when metres < 2000 then 1 when metres < 5000 then 2 when metres < 10000 then 3 when metres < 25000 then 4 else 5 end as band_order,
      case when metres < 2000 then 'Within 2 km' when metres < 5000 then '2–5 km' when metres < 10000 then '5–10 km' when metres < 25000 then '10–25 km' else '25–50 km' end as band_label
    from eligible e
  )
  select b.id,b.display_name,b.country_of_origin,b.prefecture,b.avatar_url,b.band_label
  from bands b
  order by b.band_order, b.shared_interests desc, random()
  limit 30;
end;
$$;
revoke all on function public.afrolink_nearby_members() from public, anon;
grant execute on function public.afrolink_nearby_members() to authenticated;

-- Stories: each record expires exactly 24 hours after creation.
create table if not exists public.stories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  media_path text not null,
  caption text not null default '' check (char_length(caption) <= 240),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours')
);
create index if not exists stories_active_idx on public.stories (expires_at, created_at desc);

create or replace function public.afrolink_enforce_story_expiry()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.created_at := now();
  new.expires_at := new.created_at + interval '24 hours';
  return new;
end;
$$;
drop trigger if exists afrolink_story_expiry on public.stories;
create trigger afrolink_story_expiry
before insert on public.stories
for each row execute function public.afrolink_enforce_story_expiry();

do $$ begin
  if not exists (select 1 from pg_constraint where conname='stories_user_profile_fk' and conrelid='public.stories'::regclass) then
    alter table public.stories add constraint stories_user_profile_fk foreign key (user_id) references public.profiles(id) on delete cascade;
  end if;
end $$;
alter table public.stories enable row level security;
revoke all on table public.stories from anon, authenticated;
grant select, insert, delete on table public.stories to authenticated;
drop policy if exists "Members view active stories" on public.stories;
create policy "Members view active stories" on public.stories
  for select to authenticated using (expires_at > now());
drop policy if exists "Members create own stories" on public.stories;
create policy "Members create own stories" on public.stories
  for insert to authenticated with check (user_id = (select auth.uid()) and split_part(media_path,'/',1) = (select auth.uid())::text);
drop policy if exists "Members delete own stories" on public.stories;
create policy "Members delete own stories" on public.stories
  for delete to authenticated using (user_id = (select auth.uid()));

-- Private story media. Signed URLs are issued only for active stories, and
-- the storage read policy stops access as soon as the associated story expires.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('story-media','story-media',false,15728640,array['image/jpeg','image/png','image/webp','video/mp4','video/webm'])
on conflict (id) do update set public=false,file_size_limit=15728640,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists "Public can view story media" on storage.objects;
drop policy if exists "Members view active story media" on storage.objects;
create policy "Members view active story media" on storage.objects for select to authenticated using (bucket_id='story-media' and exists (select 1 from public.stories s where s.media_path=name and s.expires_at>now()));
drop policy if exists "Members upload own story media" on storage.objects;
create policy "Members upload own story media" on storage.objects for insert to authenticated
  with check (bucket_id='story-media' and (storage.foldername(name))[1]=(select auth.uid())::text);
drop policy if exists "Members delete own story media" on storage.objects;
create policy "Members delete own story media" on storage.objects for delete to authenticated
  using (bucket_id='story-media' and (storage.foldername(name))[1]=(select auth.uid())::text);

-- Expired story rows are immediately invisible through the SELECT policy and
-- the app query. A scheduled retention job can physically purge old rows and
-- Storage objects as part of production operations.

-- Privacy notes:
-- * Never grant SELECT on member_private_locations.
-- * Do not expose latitude/longitude from any RPC or profile endpoint.
-- * Nearby results intentionally use approximate bands and random order
--   within each band; exact nearest-first ordering is not exposed.
-- * Existing private_account preference is respected.
