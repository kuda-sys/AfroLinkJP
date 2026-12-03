-- v0.16 targeted profile repair. For an existing v0.15 database. No profile data is deleted.
-- Run in SQL Editor as project owner; review custom policies first.
begin;
alter table public.profiles enable row level security;

revoke all on table public.profiles from anon, authenticated;
grant select on table public.profiles to authenticated;
grant insert, update on table public.profiles to authenticated;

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

commit;

-- Read-only checks: public media is deliberately public.
select id, public, file_size_limit, allowed_mime_types from storage.buckets where id='profile-media';
select schemaname, tablename, policyname, cmd, roles from pg_policies where (schemaname='public' and tablename='profiles') or (schemaname='storage' and tablename='objects' and policyname ilike '%profile media%') order by schemaname,policyname;
