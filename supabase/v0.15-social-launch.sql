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
