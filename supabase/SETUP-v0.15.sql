-- AfroLinkJP v0.15 complete repair and setup (ordered migrations). Back up production first.

-- ===== schema.sql =====
-- AfroLinkJP v0.06 — Supabase Stage 2 schema
-- Run once in Supabase Dashboard > SQL Editor.
-- This migration is intentionally limited to accounts, member profiles and settings.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Member' check (char_length(display_name) between 1 and 60),
  country_of_origin text not null default '',
  prefecture text not null default '',
  bio text not null default '' check (char_length(bio) <= 300),
  interests text[] not null default '{}',
  avatar_url text,
  cover_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists profiles_display_name_idx on public.profiles using btree (display_name);
create index if not exists profiles_prefecture_idx on public.profiles using btree (prefecture);

create table if not exists public.user_settings (
  user_id uuid primary key references auth.users(id) on delete cascade,
  private_account boolean not null default false,
  email_updates boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.user_settings enable row level security;

revoke all on table public.profiles from anon, authenticated;
grant select on table public.profiles to authenticated;
grant insert, update on table public.profiles to authenticated;
revoke all on table public.user_settings from anon, authenticated;
grant select, insert, update on table public.user_settings to authenticated;

drop policy if exists "Authenticated members can view profiles" on public.profiles;
create policy "Authenticated members can view profiles"
on public.profiles for select to authenticated using (true);

drop policy if exists "Members create their own profile" on public.profiles;
create policy "Members create their own profile"
on public.profiles for insert to authenticated
with check ((select auth.uid()) = id);

drop policy if exists "Members update their own profile" on public.profiles;
create policy "Members update their own profile"
on public.profiles for update to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

drop policy if exists "Members read their own settings" on public.user_settings;
create policy "Members read their own settings"
on public.user_settings for select to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Members create their own settings" on public.user_settings;
create policy "Members create their own settings"
on public.user_settings for insert to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Members update their own settings" on public.user_settings;
create policy "Members update their own settings"
on public.user_settings for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

-- Create a profile and private settings row automatically when Supabase Auth
-- creates a member. Metadata is only used for display fields, never privileges.
create or replace function public.handle_new_afrolink_member()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, country_of_origin, prefecture)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'display_name', ''), split_part(new.email, '@', 1), 'Member'),
    coalesce(new.raw_user_meta_data ->> 'country_of_origin', ''),
    coalesce(new.raw_user_meta_data ->> 'prefecture', '')
  )
  on conflict (id) do nothing;

  insert into public.user_settings (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_afrolink on auth.users;
create trigger on_auth_user_created_afrolink
after insert on auth.users
for each row execute procedure public.handle_new_afrolink_member();

-- Profile media bucket: public reads for profile photos; writes are restricted
-- to the authenticated user's own UUID folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('profile-media', 'profile-media', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Public can view profile media" on storage.objects;
create policy "Public can view profile media"
on storage.objects for select to public
using (bucket_id = 'profile-media');

drop policy if exists "Members upload their own profile media" on storage.objects;
create policy "Members upload their own profile media"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'profile-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "Members update their own profile media" on storage.objects;
create policy "Members update their own profile media"
on storage.objects for update to authenticated
using (
  bucket_id = 'profile-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
)
with check (
  bucket_id = 'profile-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "Members delete their own profile media" on storage.objects;
create policy "Members delete their own profile media"
on storage.objects for delete to authenticated
using (
  bucket_id = 'profile-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

-- Notes:
-- 1. Leave Supabase Authentication > Email > Confirm email enabled.
-- 2. Add your GitHub Pages site URL under Authentication > URL Configuration:
--    Site URL: https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/
--    Redirect URLs: https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/**
-- 3. Configure SMTP/custom email delivery before public launch.
-- 4. Do not expose a service_role or secret key in this static website.

-- ===== v0.10-location-stories.sql =====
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

-- ===== v0.12-communities-foundation.sql =====
-- AfroLinkJP v0.12 — Communities foundation
-- Additive migration. Run AFTER schema.sql and v0.10-location-stories.sql.
-- Creates community records and membership only. Posts/comments/reactions are later phases.

begin;

create table if not exists public.communities (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 3 and 80),
  description text not null default '' check (char_length(description) <= 2000),
  category text not null default 'General' check (char_length(category) between 1 and 60),
  cover_url text,
  icon_url text,
  privacy text not null default 'public' check (privacy in ('public', 'private')),
  discoverable boolean not null default true,
  rules text not null default '' check (char_length(rules) <= 5000),
  owner_id uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists communities_created_at_idx on public.communities (created_at desc);
create index if not exists communities_category_idx on public.communities (category);
create index if not exists communities_discoverable_idx on public.communities (discoverable, privacy);
create index if not exists communities_owner_idx on public.communities (owner_id);

create table if not exists public.community_members (
  id uuid primary key default gen_random_uuid(),
  community_id uuid not null references public.communities(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'admin', 'moderator', 'member')),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected', 'banned', 'left')),
  requested_at timestamptz not null default now(),
  approved_at timestamptz,
  updated_at timestamptz not null default now(),
  unique (community_id, user_id)
);

create index if not exists community_members_user_status_idx on public.community_members (user_id, status);
create index if not exists community_members_community_status_idx on public.community_members (community_id, status);
create index if not exists community_members_community_role_idx on public.community_members (community_id, role);

-- Security-definer helpers avoid recursive RLS checks on community_members.
create or replace function public.is_community_member(p_community_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.community_members cm
    where cm.community_id = p_community_id
      and cm.user_id = (select auth.uid())
      and cm.status = 'approved'
  );
$$;

create or replace function public.is_community_moderator(p_community_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.community_members cm
    where cm.community_id = p_community_id
      and cm.user_id = (select auth.uid())
      and cm.status = 'approved'
      and cm.role in ('owner', 'admin', 'moderator')
  );
$$;

create or replace function public.is_community_owner(p_community_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.community_members cm
    where cm.community_id = p_community_id
      and cm.user_id = (select auth.uid())
      and cm.status = 'approved'
      and cm.role = 'owner'
  );
$$;

revoke all on function public.is_community_member(uuid) from public;
revoke all on function public.is_community_moderator(uuid) from public;
revoke all on function public.is_community_owner(uuid) from public;
grant execute on function public.is_community_member(uuid) to authenticated;
grant execute on function public.is_community_moderator(uuid) to authenticated;
grant execute on function public.is_community_owner(uuid) to authenticated;

-- A creator is automatically recorded as the community owner.
create or replace function public.add_community_owner_membership()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.community_members
    (community_id, user_id, role, status, approved_at)
  values
    (new.id, new.owner_id, 'owner', 'approved', now())
  on conflict (community_id, user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists communities_add_owner_membership on public.communities;
create trigger communities_add_owner_membership
after insert on public.communities
for each row execute function public.add_community_owner_membership();

-- Owner identity cannot be changed through ordinary client updates.
create or replace function public.prevent_community_owner_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.owner_id is distinct from old.owner_id then
    raise exception 'Community ownership cannot be changed through this operation';
  end if;
  return new;
end;
$$;

drop trigger if exists communities_owner_immutable on public.communities;
create trigger communities_owner_immutable
before update of owner_id on public.communities
for each row execute function public.prevent_community_owner_change();

alter table public.communities enable row level security;
alter table public.community_members enable row level security;

revoke all on public.communities from anon, authenticated;
revoke all on public.community_members from anon, authenticated;
grant select on public.communities to anon, authenticated;
grant insert, update, delete on public.communities to authenticated;
grant select, insert, update, delete on public.community_members to authenticated;

-- Public communities are readable by everyone. Discoverable private communities
-- expose their directory listing only; their member-only content is not created here.
-- Non-discoverable private communities are visible only to approved members.
drop policy if exists communities_directory_read on public.communities;
create policy communities_directory_read
on public.communities for select
to anon, authenticated
using (
  (privacy = 'public')
  or (discoverable = true)
  or (auth.uid() is not null and public.is_community_member(id))
);

drop policy if exists communities_create_self on public.communities;
create policy communities_create_self
on public.communities for insert
to authenticated
with check (owner_id = (select auth.uid()));

drop policy if exists communities_update_moderators on public.communities;
create policy communities_update_moderators
on public.communities for update
to authenticated
using (public.is_community_moderator(id))
with check (public.is_community_moderator(id));

drop policy if exists communities_delete_owner on public.communities;
create policy communities_delete_owner
on public.communities for delete
to authenticated
using (owner_id = (select auth.uid()));

-- Membership identity and the owner role cannot be reassigned by a client update.
create or replace function public.protect_community_membership_identity()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.community_id is distinct from old.community_id
     or new.user_id is distinct from old.user_id
     or (old.role = 'owner' and new.role <> 'owner')
     or (old.role <> 'owner' and new.role = 'owner') then
    raise exception 'Community membership identity and ownership are protected';
  end if;
  return new;
end;
$$;

drop trigger if exists community_members_identity_immutable on public.community_members;
create trigger community_members_identity_immutable
before update on public.community_members
for each row execute function public.protect_community_membership_identity();

-- A user may see their own membership record. Approved members may see the
-- approved member directory for their community. Moderators can see all requests.
drop policy if exists community_members_read on public.community_members;
create policy community_members_read
on public.community_members for select
to authenticated
using (
  user_id = (select auth.uid())
  or (status = 'approved' and public.is_community_member(community_id))
  or public.is_community_moderator(community_id)
);

-- Public communities join immediately; private communities create a pending request.
-- Clients cannot choose their own role or membership status.
drop policy if exists community_members_request_join on public.community_members;
create policy community_members_request_join
on public.community_members for insert
to authenticated
with check (
  user_id = (select auth.uid())
  and role = 'member'
  and status = case
    when exists (
      select 1 from public.communities c
      where c.id = community_id and c.privacy = 'public'
    ) then 'approved'
    else 'pending'
  end
  and approved_at is null
);

-- Only approved community moderators can approve/reject requests or change
-- member/moderator roles. Owner assignment is reserved for the creation trigger.
drop policy if exists community_members_moderator_update on public.community_members;
create policy community_members_moderator_update
on public.community_members for update
to authenticated
using (public.is_community_moderator(community_id))
with check (
  public.is_community_moderator(community_id)
  and role in ('moderator', 'member', 'admin')
  and (role <> 'admin' or public.is_community_owner(community_id))
);

-- Members may leave voluntarily. Moderators may remove non-owner memberships.
drop policy if exists community_members_leave_or_remove on public.community_members;
create policy community_members_leave_or_remove
on public.community_members for delete
to authenticated
using (
  (user_id = (select auth.uid()) and role <> 'owner')
  or (public.is_community_moderator(community_id) and role <> 'owner')
);

commit;

-- After running this migration, verify with:
-- select table_name from information_schema.tables
-- where table_schema = 'public' and table_name in ('communities','community_members');

-- ===== v0.14-core-reconstruction.sql =====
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

-- ===== v0.15-social-launch.sql =====
-- Apply after schema.sql, v0.10, v0.12, v0.14. Additive, no deletes of member data.
BEGIN;
-- Public member feed. No fake seed data.
create table if not exists public.afj_posts(id uuid primary key default gen_random_uuid(), author_id uuid not null references public.profiles(id) on delete cascade, body text not null default '' check(length(body)<=5000), media_path text, media_type text check(media_type in ('image','video')), repost_id uuid references public.afj_posts(id) on delete set null, created_at timestamptz not null default now(), check((media_path is null and media_type is null) or (media_path is not null and media_type is not null and split_part(media_path,'/',1)=author_id::text)));
create table if not exists public.afj_likes(post_id uuid references public.afj_posts(id) on delete cascade, user_id uuid references public.profiles(id) on delete cascade, primary key(post_id,user_id));
create table if not exists public.afj_comments(id uuid primary key default gen_random_uuid(), post_id uuid not null references public.afj_posts(id) on delete cascade, author_id uuid not null references public.profiles(id) on delete cascade, parent_id uuid, body text not null check(length(btrim(body)) between 1 and 2000), created_at timestamptz not null default now(), unique(id,post_id), foreign key(parent_id,post_id) references public.afj_comments(id,post_id) on delete cascade);
create table if not exists public.afj_comment_reactions(comment_id uuid references public.afj_comments(id) on delete cascade,user_id uuid references public.profiles(id) on delete cascade,emoji text not null check(emoji in ('❤️','😂','👍','🔥','👏','🙌')), primary key(comment_id,user_id));
create table if not exists public.afj_follows(follower_id uuid references public.profiles(id) on delete cascade, following_id uuid references public.profiles(id) on delete cascade, primary key(follower_id,following_id),check(follower_id<>following_id));
create table if not exists public.afj_saved(user_id uuid references public.profiles(id) on delete cascade,post_id uuid references public.afj_posts(id) on delete cascade,primary key(user_id,post_id));
-- Listing verification is a manual review, not a self-asserted badge.
create table if not exists public.afj_verifications(user_id uuid references public.profiles(id) on delete cascade,category text check(category in ('AfroJobs','AfroMarket','AfroBusiness','AfroFood','AfroEvents')),organisation text not null check(length(organisation) between 2 and 150),website text not null default '' check(length(website)<=500),details text not null check(length(details) between 5 and 2000),status text not null default 'pending' check(status in ('pending','approved','rejected')),created_at timestamptz default now(),primary key(user_id,category));
create table if not exists public.afj_listings(id uuid primary key default gen_random_uuid(),author_id uuid not null references public.profiles(id) on delete cascade,category text not null check(category in ('AfroJobs','AfroMarket','AfroBusiness','AfroFood','AfroEvents')),title text not null check(length(title) between 2 and 120),description text not null check(length(description) between 5 and 3000),place text not null check(length(place)<=100),price text not null default '' check(length(price)<=100),kind text not null default '' check(length(kind)<=60),status text not null default 'pending' check(status in ('pending','approved','rejected')),created_at timestamptz not null default now());
create table if not exists public.afj_reports(id uuid primary key default gen_random_uuid(), reporter_id uuid not null references public.profiles(id) on delete cascade,listing_id uuid not null references public.afj_listings(id) on delete cascade,reason text not null check(length(reason) between 5 and 1000),created_at timestamptz default now());
-- Only database admins can change review status. Authenticated users cannot grant privileges to themselves.
create or replace function public.afj_verified(p_user uuid,p_category text) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.afj_verifications where user_id=p_user and category=p_category and status='approved') $$;
revoke all on function public.afj_verified(uuid,text) from public,anon; grant execute on function public.afj_verified(uuid,text) to authenticated;
-- Direct messages: pair requests and read receipts; writes via checked RPCs.
create table if not exists public.afj_threads(id uuid primary key default gen_random_uuid(), initiator uuid not null references public.profiles(id) on delete cascade, recipient uuid not null references public.profiles(id) on delete cascade, status text not null default 'pending' check(status in ('pending','accepted','declined')),created_at timestamptz default now(), check(initiator<>recipient));
create unique index if not exists afj_thread_pair on public.afj_threads((least(initiator,recipient)),(greatest(initiator,recipient)));
create table if not exists public.afj_messages(id uuid primary key default gen_random_uuid(),thread_id uuid not null references public.afj_threads(id) on delete cascade,sender_id uuid not null references public.profiles(id) on delete cascade,body text not null default '' check(length(body)<=3000),post_id uuid references public.afj_posts(id) on delete set null,created_at timestamptz not null default now(),read_at timestamptz);
create or replace function public.afj_start_message(p_recipient uuid,p_body text,p_post uuid default null) returns uuid language plpgsql security definer set search_path='' as $$ declare me uuid:=auth.uid(); t public.afj_threads%rowtype; begin
if me is null or p_recipient=me or p_recipient is null or (length(btrim(coalesce(p_body,'')))=0 and p_post is null) then raise exception 'Invalid recipient'; end if;
insert into public.afj_threads(initiator,recipient) values(me,p_recipient) on conflict do nothing;
select * into t from public.afj_threads where least(initiator,recipient)=least(me,p_recipient) and greatest(initiator,recipient)=greatest(me,p_recipient) for update;
if t.status='declined' or (t.status='pending' and (t.initiator<>me or exists(select 1 from public.afj_messages where thread_id=t.id))) then raise exception 'Wait for the recipient to accept the request'; end if;
insert into public.afj_messages(thread_id,sender_id,body,post_id) values(t.id,me,btrim(coalesce(p_body,'')),p_post);return t.id;end $$;
create or replace function public.afj_answer_request(p_thread uuid,p_accept boolean) returns void language plpgsql security definer set search_path='' as $$ begin update public.afj_threads set status=case when p_accept then 'accepted' else 'declined' end where id=p_thread and recipient=auth.uid() and status='pending';if not found then raise exception 'Request unavailable';end if;end $$;
create or replace function public.afj_mark_read(p_thread uuid) returns void language sql security definer set search_path='' as $$ update public.afj_messages m set read_at=now() where m.thread_id=p_thread and m.sender_id<>auth.uid() and m.read_at is null and exists(select 1 from public.afj_threads t where t.id=p_thread and auth.uid() in(t.initiator,t.recipient)) $$;
-- Community chat uses existing membership and roles, not unauthenticated broadcast payloads.
create table if not exists public.afj_room_messages(id uuid primary key default gen_random_uuid(),community_id uuid not null references public.communities(id) on delete cascade,author_id uuid not null references public.profiles(id) on delete cascade,body text not null check(length(btrim(body)) between 1 and 500),created_at timestamptz default now());
-- Independent dating identity. Only owner can read full row. Discovery returns limited fields and never account UUIDs or coordinates.
create table if not exists public.afj_dating(user_id uuid primary key references public.profiles(id) on delete cascade, dating_id uuid unique not null default gen_random_uuid(),enabled boolean not null default false,alias text not null check(length(alias) between 1 and 60),photo_path text,age integer not null check(age between 18 and 100),gender text not null check(gender in ('Woman','Man','Nonbinary','Other')),seeking text not null check(seeking in ('Anyone','Woman','Man','Nonbinary','Other')),min_age integer not null check(min_age between 18 and 100),max_age integer not null check(max_age between 18 and 100),bio text not null default '' check(length(bio)<=500),interests text not null default '' check(length(interests)<=300),use_distance boolean not null default false,radius integer not null default 50 check(radius in(10,25,50,100,250)),check(min_age<=max_age),check(photo_path is null or split_part(photo_path,'/',1)=dating_id::text));
create table if not exists public.afj_dating_blocks(user_id uuid references public.profiles(id) on delete cascade,blocked_id uuid references public.afj_dating(dating_id) on delete cascade,primary key(user_id,blocked_id));
create table if not exists public.afj_dating_interests(user_id uuid references public.profiles(id) on delete cascade,target_id uuid references public.afj_dating(dating_id) on delete cascade,primary key(user_id,target_id));
create or replace function public.afj_dating_discover() returns table(dating_id uuid,alias text,photo_path text,age integer,gender text,bio text,interests text,distance_band text,score integer,interested boolean,mutual boolean) language sql stable security definer set search_path='' as $$
with me as(select d.*,l.location as loc from public.afj_dating d left join public.member_private_locations l on l.user_id=d.user_id and l.updated_at>now()-interval '24 hours' and d.use_distance where d.user_id=auth.uid() and d.enabled), eligible as(select d.*,m.interests my_interests,m.user_id my_id,case when m.use_distance and d.use_distance and l.location is not null and m.loc is not null then extensions.st_distance(m.loc,l.location) end metres,m.radius my_radius from me m join public.afj_dating d on d.enabled and d.user_id<>m.user_id and d.age between m.min_age and m.max_age and m.age between d.min_age and d.max_age and (m.seeking='Anyone' or m.seeking=d.gender) and (d.seeking='Anyone' or d.seeking=m.gender) left join public.member_private_locations l on l.user_id=d.user_id and l.updated_at>now()-interval '24 hours' where not exists(select 1 from public.afj_dating_blocks b where (b.user_id=m.user_id and b.blocked_id=d.dating_id) or (b.user_id=d.user_id and b.blocked_id=m.dating_id)))
select e.dating_id,e.alias,e.photo_path,e.age,e.gender,e.bio,e.interests,case when metres is null then 'Distance not shared' when metres<10000 then 'Within 10 km' when metres<25000 then '10–25 km' when metres<50000 then '25–50 km' when metres<100000 then '50–100 km' else '100–250 km' end, (select count(distinct trim(x))::integer from unnest(string_to_array(lower(e.interests),',')) x where trim(x)<>'' and trim(x) in(select trim(y) from unnest(string_to_array(lower(e.my_interests),',')) y)),exists(select 1 from public.afj_dating_interests i where i.user_id=e.my_id and i.target_id=e.dating_id), exists(select 1 from public.afj_dating_interests i where i.user_id=e.user_id and i.target_id=(select m.dating_id from me m)) and exists(select 1 from public.afj_dating_interests i where i.user_id=e.my_id and i.target_id=e.dating_id) from eligible e where metres is null or metres<=least(e.radius,e.my_radius)*1000 order by 9 desc,case when metres is null then 6 when metres<10000 then 1 when metres<25000 then 2 when metres<50000 then 3 when metres<100000 then 4 else 5 end, e.dating_id limit 100 $$;
-- Signed dating photos are visible only to currently eligible matches. No public profile URL or account UUID in object path.
create or replace function public.afj_dating_photo_read(p_name text) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.afj_dating d where d.user_id=auth.uid() and split_part(p_name,'/',1)=d.dating_id::text) or exists(select 1 from public.afj_dating_discover() d where d.photo_path=p_name) $$;
create or replace function public.afj_dating_photo_write(p_name text) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.afj_dating d where d.user_id=auth.uid() and split_part(p_name,'/',1)=d.dating_id::text) $$;

alter table public.afj_posts enable row level security; revoke all on public.afj_posts from anon,authenticated; grant select,insert,delete on public.afj_posts to authenticated;
drop policy if exists afj_posts_select on public.afj_posts; create policy afj_posts_select on public.afj_posts for select to authenticated using (true);
drop policy if exists afj_posts_insert on public.afj_posts; create policy afj_posts_insert on public.afj_posts for insert to authenticated with check (author_id=auth.uid() and (length(btrim(body))>0 or media_path is not null or repost_id is not null));
drop policy if exists afj_posts_delete on public.afj_posts; create policy afj_posts_delete on public.afj_posts for delete to authenticated using (author_id=auth.uid());

alter table public.afj_likes enable row level security; revoke all on public.afj_likes from anon,authenticated; grant select,insert,delete on public.afj_likes to authenticated;
drop policy if exists afj_likes_select on public.afj_likes; create policy afj_likes_select on public.afj_likes for select to authenticated using (true);
drop policy if exists afj_likes_insert on public.afj_likes; create policy afj_likes_insert on public.afj_likes for insert to authenticated with check (user_id=auth.uid());
drop policy if exists afj_likes_delete on public.afj_likes; create policy afj_likes_delete on public.afj_likes for delete to authenticated using (user_id=auth.uid());

alter table public.afj_comments enable row level security; revoke all on public.afj_comments from anon,authenticated; grant select,insert,delete on public.afj_comments to authenticated;
drop policy if exists afj_comments_select on public.afj_comments; create policy afj_comments_select on public.afj_comments for select to authenticated using (true);
drop policy if exists afj_comments_insert on public.afj_comments; create policy afj_comments_insert on public.afj_comments for insert to authenticated with check (author_id=auth.uid());
drop policy if exists afj_comments_delete on public.afj_comments; create policy afj_comments_delete on public.afj_comments for delete to authenticated using (author_id=auth.uid());

alter table public.afj_comment_reactions enable row level security; revoke all on public.afj_comment_reactions from anon,authenticated; grant select,insert,update,delete on public.afj_comment_reactions to authenticated;
drop policy if exists afj_comment_reactions_select on public.afj_comment_reactions; create policy afj_comment_reactions_select on public.afj_comment_reactions for select to authenticated using (true);
drop policy if exists afj_comment_reactions_insert on public.afj_comment_reactions; create policy afj_comment_reactions_insert on public.afj_comment_reactions for insert to authenticated with check (user_id=auth.uid());
drop policy if exists afj_comment_reactions_update on public.afj_comment_reactions; create policy afj_comment_reactions_update on public.afj_comment_reactions for update to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
drop policy if exists afj_comment_reactions_delete on public.afj_comment_reactions; create policy afj_comment_reactions_delete on public.afj_comment_reactions for delete to authenticated using (user_id=auth.uid());

alter table public.afj_follows enable row level security; revoke all on public.afj_follows from anon,authenticated; grant select,insert,delete on public.afj_follows to authenticated;
drop policy if exists afj_follows_select on public.afj_follows; create policy afj_follows_select on public.afj_follows for select to authenticated using (true);
drop policy if exists afj_follows_insert on public.afj_follows; create policy afj_follows_insert on public.afj_follows for insert to authenticated with check (follower_id=auth.uid());
drop policy if exists afj_follows_delete on public.afj_follows; create policy afj_follows_delete on public.afj_follows for delete to authenticated using (follower_id=auth.uid());

alter table public.afj_saved enable row level security; revoke all on public.afj_saved from anon,authenticated; grant select,insert,delete on public.afj_saved to authenticated;
drop policy if exists afj_saved_select on public.afj_saved; create policy afj_saved_select on public.afj_saved for select to authenticated using (user_id=auth.uid());
drop policy if exists afj_saved_insert on public.afj_saved; create policy afj_saved_insert on public.afj_saved for insert to authenticated with check (user_id=auth.uid());
drop policy if exists afj_saved_delete on public.afj_saved; create policy afj_saved_delete on public.afj_saved for delete to authenticated using (user_id=auth.uid());

alter table public.afj_verifications enable row level security; revoke all on public.afj_verifications from anon,authenticated; grant select,insert on public.afj_verifications to authenticated;
drop policy if exists afj_verifications_select on public.afj_verifications; create policy afj_verifications_select on public.afj_verifications for select to authenticated using (user_id=auth.uid());
drop policy if exists afj_verifications_insert on public.afj_verifications; create policy afj_verifications_insert on public.afj_verifications for insert to authenticated with check (user_id=auth.uid() and status='pending');

alter table public.afj_listings enable row level security; revoke all on public.afj_listings from anon,authenticated; grant select,insert,delete on public.afj_listings to authenticated;
drop policy if exists afj_listings_select on public.afj_listings; create policy afj_listings_select on public.afj_listings for select to authenticated using (author_id=auth.uid() or (status='approved' and public.afj_verified(author_id,category)));
drop policy if exists afj_listings_insert on public.afj_listings; create policy afj_listings_insert on public.afj_listings for insert to authenticated with check (author_id=auth.uid() and status='pending' and public.afj_verified(author_id,category));
drop policy if exists afj_listings_delete on public.afj_listings; create policy afj_listings_delete on public.afj_listings for delete to authenticated using (author_id=auth.uid());

alter table public.afj_reports enable row level security; revoke all on public.afj_reports from anon,authenticated; grant insert on public.afj_reports to authenticated;
drop policy if exists afj_reports_insert on public.afj_reports; create policy afj_reports_insert on public.afj_reports for insert to authenticated with check (reporter_id=auth.uid());

alter table public.afj_threads enable row level security; revoke all on public.afj_threads from anon,authenticated; grant select on public.afj_threads to authenticated;
drop policy if exists afj_threads_select on public.afj_threads; create policy afj_threads_select on public.afj_threads for select to authenticated using (auth.uid() in(initiator,recipient));

alter table public.afj_messages enable row level security; revoke all on public.afj_messages from anon,authenticated; grant select on public.afj_messages to authenticated;
drop policy if exists afj_messages_select on public.afj_messages; create policy afj_messages_select on public.afj_messages for select to authenticated using (exists(select 1 from public.afj_threads t where t.id=thread_id and auth.uid() in(t.initiator,t.recipient)));

alter table public.afj_room_messages enable row level security; revoke all on public.afj_room_messages from anon,authenticated; grant select,insert,delete on public.afj_room_messages to authenticated;
drop policy if exists afj_room_messages_select on public.afj_room_messages; create policy afj_room_messages_select on public.afj_room_messages for select to authenticated using (public.is_community_member(community_id));
drop policy if exists afj_room_messages_insert on public.afj_room_messages; create policy afj_room_messages_insert on public.afj_room_messages for insert to authenticated with check (author_id=auth.uid() and public.is_community_member(community_id));
drop policy if exists afj_room_messages_delete on public.afj_room_messages; create policy afj_room_messages_delete on public.afj_room_messages for delete to authenticated using (author_id=auth.uid() or public.is_community_moderator(community_id));

alter table public.afj_dating enable row level security; revoke all on public.afj_dating from anon,authenticated; grant select,insert,update,delete on public.afj_dating to authenticated;
drop policy if exists afj_dating_select on public.afj_dating; create policy afj_dating_select on public.afj_dating for select to authenticated using (user_id=auth.uid());
drop policy if exists afj_dating_insert on public.afj_dating; create policy afj_dating_insert on public.afj_dating for insert to authenticated with check (user_id=auth.uid());
drop policy if exists afj_dating_update on public.afj_dating; create policy afj_dating_update on public.afj_dating for update to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
drop policy if exists afj_dating_delete on public.afj_dating; create policy afj_dating_delete on public.afj_dating for delete to authenticated using (user_id=auth.uid());

alter table public.afj_dating_blocks enable row level security; revoke all on public.afj_dating_blocks from anon,authenticated; grant select,insert,delete on public.afj_dating_blocks to authenticated;
drop policy if exists afj_dating_blocks_select on public.afj_dating_blocks; create policy afj_dating_blocks_select on public.afj_dating_blocks for select to authenticated using (user_id=auth.uid());
drop policy if exists afj_dating_blocks_insert on public.afj_dating_blocks; create policy afj_dating_blocks_insert on public.afj_dating_blocks for insert to authenticated with check (user_id=auth.uid());
drop policy if exists afj_dating_blocks_delete on public.afj_dating_blocks; create policy afj_dating_blocks_delete on public.afj_dating_blocks for delete to authenticated using (user_id=auth.uid());

alter table public.afj_dating_interests enable row level security; revoke all on public.afj_dating_interests from anon,authenticated; grant select,insert,delete on public.afj_dating_interests to authenticated;
drop policy if exists afj_dating_interests_select on public.afj_dating_interests; create policy afj_dating_interests_select on public.afj_dating_interests for select to authenticated using (user_id=auth.uid());
drop policy if exists afj_dating_interests_insert on public.afj_dating_interests; create policy afj_dating_interests_insert on public.afj_dating_interests for insert to authenticated with check (user_id=auth.uid() and exists(select 1 from public.afj_dating_discover() d where d.dating_id=target_id));
drop policy if exists afj_dating_interests_delete on public.afj_dating_interests; create policy afj_dating_interests_delete on public.afj_dating_interests for delete to authenticated using (user_id=auth.uid());
revoke all on function public.afj_start_message(uuid,text,uuid) from public,anon; grant execute on function public.afj_start_message(uuid,text,uuid) to authenticated;
revoke all on function public.afj_answer_request(uuid,boolean) from public,anon; grant execute on function public.afj_answer_request(uuid,boolean) to authenticated;
revoke all on function public.afj_mark_read(uuid) from public,anon; grant execute on function public.afj_mark_read(uuid) to authenticated;
revoke all on function public.afj_dating_discover() from public,anon; grant execute on function public.afj_dating_discover() to authenticated;
revoke all on function public.afj_dating_photo_read(text) from public,anon; grant execute on function public.afj_dating_photo_read(text) to authenticated;
revoke all on function public.afj_dating_photo_write(text) from public,anon; grant execute on function public.afj_dating_photo_write(text) to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
('feed-media','feed-media',false,52428800,array['image/jpeg','image/png','image/webp','video/mp4','video/webm']),
('dating-media','dating-media',false,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists feed_media_select on storage.objects; create policy feed_media_select on storage.objects for select to authenticated using (bucket_id='feed-media' and (exists(select 1 from public.afj_posts p where p.media_path=name) or split_part(name,'/',1)=auth.uid()::text));
drop policy if exists feed_media_insert on storage.objects; create policy feed_media_insert on storage.objects for insert to authenticated with check (bucket_id='feed-media' and (split_part(name,'/',1)=auth.uid()::text));
drop policy if exists feed_media_delete on storage.objects; create policy feed_media_delete on storage.objects for delete to authenticated using (bucket_id='feed-media' and (split_part(name,'/',1)=auth.uid()::text));
drop policy if exists dating_media_select on storage.objects; create policy dating_media_select on storage.objects for select to authenticated using (bucket_id='dating-media' and (public.afj_dating_photo_read(name)));
drop policy if exists dating_media_insert on storage.objects; create policy dating_media_insert on storage.objects for insert to authenticated with check (bucket_id='dating-media' and (public.afj_dating_photo_write(name)));
drop policy if exists dating_media_delete on storage.objects; create policy dating_media_delete on storage.objects for delete to authenticated using (bucket_id='dating-media' and (public.afj_dating_photo_write(name)));
create or replace function public.afj_reapply(p_category text,p_org text,p_website text,p_details text) returns void language plpgsql security definer set search_path='' as $$ begin
update public.afj_verifications set organisation=p_org,website=p_website,details=p_details,status='pending',created_at=now() where user_id=auth.uid() and category=p_category and status='rejected';
if not found then raise exception 'Only rejected applications can be resubmitted';end if;end $$;
revoke all on function public.afj_reapply(text,text,text,text) from public,anon;grant execute on function public.afj_reapply(text,text,text,text) to authenticated;
-- Keep the anonymous dating identifier stable after creation.
revoke update on public.afj_dating from authenticated;
grant update(enabled,alias,photo_path,age,gender,seeking,min_age,max_age,bio,interests,use_distance,radius) on public.afj_dating to authenticated;
create index if not exists afj_posts_date on public.afj_posts(created_at desc);
create index if not exists afj_comments_post on public.afj_comments(post_id,created_at);
create index if not exists afj_messages_thread on public.afj_messages(thread_id,created_at);
create index if not exists afj_room_messages_room on public.afj_room_messages(community_id,created_at);
commit;
