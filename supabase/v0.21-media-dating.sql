-- Apply after v0.17. Additive, transactional migration. No existing profiles or posts deleted.
begin;
create or replace function public.afj_dating_can_view(p_id uuid) returns boolean language sql stable security definer set search_path='' as $$
 select public.afj_active_member() and exists (
 select 1 from public.afj_dating m join public.afj_dating d on d.dating_id=p_id
 where m.user_id=auth.uid() and (m.dating_id=d.dating_id or (m.enabled and d.enabled
 and not exists(select 1 from public.afj_member_holds h where h.user_id=d.user_id)
 and exists(select 1 from auth.users u where u.id=d.user_id and u.email_confirmed_at is not null)
 and not exists(select 1 from public.afj_dating_blocks b where (b.user_id=m.user_id and b.blocked_id=d.dating_id) or (b.user_id=d.user_id and b.blocked_id=m.dating_id))))) $$;
create or replace function public.afj_dating_owns(p_id uuid) returns boolean language sql stable security definer set search_path='' as $$ select public.afj_active_member() and exists(select 1 from public.afj_dating d where d.dating_id=p_id and d.user_id=auth.uid()) $$;
create or replace function public.afj_dating_directory(p_offset integer default 0) returns table(dating_id uuid,alias text,photo_path text,age integer,gender text,bio text,interests text,seeking text,min_age integer,max_age integer,distance_band text,score integer,compatible boolean,interested boolean,mutual boolean) language sql stable security definer set search_path='' as $$
 with me as (select * from public.afj_dating where user_id=auth.uid() and enabled and public.afj_active_member()), matched as(select * from public.afj_dating_discover())
 select d.dating_id,d.alias,d.photo_path,d.age,d.gender,d.bio,d.interests,d.seeking,d.min_age,d.max_age,coalesce(x.distance_band,'Not shared or outside preferences'),coalesce(x.score,0),x.dating_id is not null,
 exists(select 1 from public.afj_dating_interests i where i.user_id=m.user_id and i.target_id=d.dating_id),
 exists(select 1 from public.afj_dating_interests i where i.user_id=m.user_id and i.target_id=d.dating_id) and exists(select 1 from public.afj_dating_interests i where i.user_id=d.user_id and i.target_id=m.dating_id)
 from me m join public.afj_dating d on d.dating_id<>m.dating_id and public.afj_dating_can_view(d.dating_id) left join matched x on x.dating_id=d.dating_id order by (x.dating_id is not null) desc,coalesce(x.score,0) desc,d.dating_id limit 60 offset greatest(0,coalesce(p_offset,0)) $$;
create or replace function public.afj_dating_public_profile(p_id uuid) returns table(dating_id uuid,alias text,photo_path text,age integer,gender text,bio text,interests text,seeking text,min_age integer,max_age integer) language sql stable security definer set search_path='' as $$ select d.dating_id,d.alias,d.photo_path,d.age,d.gender,d.bio,d.interests,d.seeking,d.min_age,d.max_age from public.afj_dating d where d.dating_id=p_id and public.afj_dating_can_view(p_id) $$;
create table if not exists public.afj_dating_gallery(id uuid primary key default gen_random_uuid(),dating_id uuid not null references public.afj_dating(dating_id) on delete cascade,media_path text not null unique,media_type text not null check(media_type in ('image','video')),caption text not null default '' check(length(caption)<=500),created_at timestamptz not null default now(),check(split_part(media_path,'/',1)=dating_id::text and split_part(media_path,'/',2)='gallery'));
create table if not exists public.afj_dating_messages(id uuid primary key default gen_random_uuid(),sender_id uuid not null references public.afj_dating(dating_id) on delete cascade,recipient_id uuid not null references public.afj_dating(dating_id) on delete cascade,body text not null check(length(btrim(body)) between 1 and 2000),created_at timestamptz not null default now(),check(sender_id<>recipient_id));
create index if not exists afj_dating_gallery_owner on public.afj_dating_gallery(dating_id,created_at desc);
create index if not exists afj_dating_msg_sender on public.afj_dating_messages(sender_id,created_at desc);
create index if not exists afj_dating_msg_recipient on public.afj_dating_messages(recipient_id,created_at desc);
alter table public.afj_dating_gallery enable row level security;
alter table public.afj_dating_messages enable row level security;
revoke all on public.afj_dating_gallery,public.afj_dating_messages from public,anon,authenticated;
grant select,delete on public.afj_dating_gallery to authenticated;
grant insert(dating_id,media_path,media_type,caption) on public.afj_dating_gallery to authenticated;
grant select on public.afj_dating_messages to authenticated;
grant insert(sender_id,recipient_id,body) on public.afj_dating_messages to authenticated;
drop policy if exists gallery_read on public.afj_dating_gallery;
create policy gallery_read on public.afj_dating_gallery for select to authenticated using(public.afj_dating_can_view(dating_id));
drop policy if exists gallery_add on public.afj_dating_gallery;
create policy gallery_add on public.afj_dating_gallery for insert to authenticated with check(public.afj_dating_owns(dating_id));
drop policy if exists gallery_remove on public.afj_dating_gallery;
create policy gallery_remove on public.afj_dating_gallery for delete to authenticated using(public.afj_dating_owns(dating_id));
drop policy if exists dating_message_read on public.afj_dating_messages;
create policy dating_message_read on public.afj_dating_messages for select to authenticated using((public.afj_dating_owns(sender_id) and public.afj_dating_can_view(recipient_id)) or (public.afj_dating_owns(recipient_id) and public.afj_dating_can_view(sender_id)));
drop policy if exists dating_message_send on public.afj_dating_messages;
create policy dating_message_send on public.afj_dating_messages for insert to authenticated with check(public.afj_dating_owns(sender_id) and public.afj_dating_can_view(recipient_id));
-- Server-side rate limit; cannot be bypassed by deleting messages (no delete grant).
create or replace function public.afj_dating_message_rate() returns trigger language plpgsql security definer set search_path='' as $$ begin
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(new.sender_id::text,21));
 if (select count(*) from public.afj_dating_messages where sender_id=new.sender_id and created_at>now()-interval '1 minute')>=12 then raise exception 'Please slow down before sending more messages';end if;
 new.created_at=now();return new;end $$;
drop trigger if exists afj_dating_message_rate on public.afj_dating_messages;
create trigger afj_dating_message_rate before insert on public.afj_dating_messages for each row execute function public.afj_dating_message_rate();
-- All discoverable profiles may be liked, not only reciprocal matches.
drop policy if exists afj_dating_interests_insert on public.afj_dating_interests;
create policy afj_dating_interests_insert on public.afj_dating_interests for insert to authenticated with check(user_id=auth.uid() and public.afj_dating_can_view(target_id) and not public.afj_dating_owns(target_id));
create or replace function public.afj_dating_photo_read(p_name text) returns boolean language sql stable security definer set search_path='' as $$ select public.afj_active_member() and exists(select 1 from public.afj_dating d where split_part(p_name,'/',1)=d.dating_id::text and (public.afj_dating_owns(d.dating_id) or (public.afj_dating_can_view(d.dating_id) and (d.photo_path=p_name or exists(select 1 from public.afj_dating_gallery g where g.dating_id=d.dating_id and g.media_path=p_name))))) $$;
update storage.buckets set file_size_limit=52428800,allowed_mime_types=array['image/jpeg','image/png','image/webp','video/mp4','video/webm'] where id='dating-media';
revoke all on function public.afj_dating_can_view(uuid),public.afj_dating_owns(uuid),public.afj_dating_directory(integer),public.afj_dating_public_profile(uuid),public.afj_dating_message_rate() from public,anon;
grant execute on function public.afj_dating_can_view(uuid),public.afj_dating_owns(uuid),public.afj_dating_directory(integer),public.afj_dating_public_profile(uuid) to authenticated;
commit;
