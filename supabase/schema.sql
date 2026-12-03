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
