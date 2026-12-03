-- Apply after v0.15 setup and v0.16 repair. Additive, transactional, no data reset.
begin;
create table if not exists public.afj_admins (user_id uuid primary key references auth.users(id) on delete cascade, created_at timestamptz not null default now());
create table if not exists public.afj_trusted_publishers (user_id uuid not null, category text not null, evidence text not null check(length(evidence) between 10 and 1000), valid_until timestamptz not null, primary key(user_id,category), foreign key(user_id,category) references public.afj_verifications(user_id,category) on delete cascade);
create table if not exists public.afj_admin_log (id bigint generated always as identity primary key, actor uuid, action text not null, target text not null, reason text not null, created_at timestamptz not null default now());
create table if not exists public.afj_listing_decisions (listing_id uuid primary key references public.afj_listings(id) on delete cascade, outcome text not null, reasons text[] not null, created_at timestamptz not null default now());
create table if not exists public.afj_listing_submissions (listing_id uuid primary key, user_id uuid not null, title_key text not null, created_at timestamptz not null default now());
create index if not exists afj_listing_submissions_by_user on public.afj_listing_submissions(user_id,created_at desc);
create table if not exists public.afj_member_holds (user_id uuid primary key references auth.users(id) on delete cascade, reason text not null, created_at timestamptz not null default now());
create table if not exists public.afj_hidden_content (kind text not null check(kind in ('post','comment','story','community','room_message')), target uuid not null, reason text not null, created_at timestamptz not null default now(), primary key(kind,target));
create table if not exists public.afj_content_reports (id uuid primary key default gen_random_uuid(), reporter uuid not null references public.profiles(id) on delete cascade, kind text not null check(kind in ('post','comment','profile','community','story','room_message')), target uuid not null, reason text not null check(length(btrim(reason)) between 5 and 1000), resolved boolean not null default false, created_at timestamptz not null default now(), unique(reporter,kind,target));
create table if not exists public.afj_reviewed_reports (report_id uuid primary key references public.afj_reports(id) on delete cascade, created_at timestamptz not null default now());
do $$ declare t text; begin foreach t in array array['afj_admins','afj_trusted_publishers','afj_admin_log','afj_listing_decisions','afj_listing_submissions','afj_member_holds','afj_hidden_content','afj_content_reports','afj_reviewed_reports'] loop execute format('alter table public.%I enable row level security',t); execute format('revoke all on public.%I from public, anon, authenticated',t); end loop; end $$;
create or replace function public.afj_is_admin() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.afj_admins where user_id=auth.uid()) $$;
create or replace function public.afj_active_member() returns boolean language sql stable security definer set search_path='' as $$ select auth.uid() is not null and exists(select 1 from auth.users where id=auth.uid() and email_confirmed_at is not null) and not exists(select 1 from public.afj_member_holds where user_id=auth.uid()) $$;
create or replace function public.afj_admin_gate() returns void language plpgsql security definer set search_path='' as $$ begin if not public.afj_is_admin() or not public.afj_active_member() or coalesce(auth.jwt()->>'aal','') <> 'aal2' then raise exception 'Administrator with verified MFA required' using errcode='42501'; end if; end $$;
create or replace function public.afj_visible(p_kind text,p_target uuid) returns boolean language sql stable security definer set search_path='' as $$ select not exists(select 1 from public.afj_hidden_content where kind=p_kind and target=p_target) $$;
-- Restrictive policies combine with, rather than replace, existing permissions.
do $$ declare t text; begin foreach t in array array['profiles','user_settings','afj_posts','afj_likes','afj_comments','afj_comment_reactions','afj_follows','afj_saved','afj_verifications','afj_listings','afj_reports','afj_threads','afj_messages','afj_room_messages','afj_dating','afj_dating_blocks','afj_dating_interests','stories','communities','community_members','member_private_locations'] loop execute format('drop policy if exists afj_active_guard on public.%I',t); execute format('create policy afj_active_guard on public.%I as restrictive for all to authenticated using (public.afj_active_member()) with check (public.afj_active_member())',t); end loop; end $$;
-- Protect writes made through existing SECURITY DEFINER RPCs, too.
create or replace function public.afj_write_guard() returns trigger language plpgsql security definer set search_path='' as $$ begin if auth.uid() is not null and not public.afj_active_member() then raise exception 'Account not active' using errcode='42501';end if; if tg_op='DELETE' then return old;end if;return new;end $$;
do $$ declare t text; begin foreach t in array array['profiles','user_settings','afj_posts','afj_likes','afj_comments','afj_comment_reactions','afj_follows','afj_saved','afj_verifications','afj_listings','afj_reports','afj_threads','afj_messages','afj_room_messages','afj_dating','afj_dating_blocks','afj_dating_interests','stories','communities','community_members','member_private_locations'] loop execute format('drop trigger if exists afj_write_guard on public.%I',t);execute format('create trigger afj_write_guard before insert or update or delete on public.%I for each row execute function public.afj_write_guard()',t);end loop;end $$;
do $$ declare t text; k text; begin for t,k in select * from (values ('afj_posts','post'),('afj_comments','comment'),('stories','story'),('communities','community'),('afj_room_messages','room_message')) x(t,k) loop execute format('drop policy if exists afj_visibility_guard on public.%I',t);execute format('create policy afj_visibility_guard on public.%I as restrictive for select to authenticated using (public.afj_visible(%L,id))',t,k);end loop;end $$;
drop policy if exists afj_parent_visibility_guard on public.afj_comments;
create policy afj_parent_visibility_guard on public.afj_comments as restrictive for select to authenticated using (public.afj_visible('post',post_id));
drop policy if exists afj_parent_visibility_guard on public.afj_room_messages;
create policy afj_parent_visibility_guard on public.afj_room_messages as restrictive for select to authenticated using (public.afj_visible('community',community_id));
-- Also stop new private media access by held accounts (public profile images remain public).
drop policy if exists afj_active_storage_guard on storage.objects;
create policy afj_active_storage_guard on storage.objects as restrictive for all to authenticated using (bucket_id not in ('profile-media','story-media','feed-media','dating-media') or public.afj_active_member()) with check (bucket_id not in ('profile-media','story-media','feed-media','dating-media') or public.afj_active_member());
-- New listing timestamps are server-owned. Serialize by publisher to avoid quota races.
create or replace function public.afj_listing_stamp() returns trigger language plpgsql security definer set search_path='' as $$ begin if auth.uid() is not null then perform pg_advisory_xact_lock(hashtextextended(new.author_id::text,17));new.created_at=now();if (select count(*) from public.afj_listing_submissions where user_id=new.author_id and created_at>now()-interval '24 hours')>=20 then raise exception 'Daily listing submission limit reached';end if;end if;return new;end $$;
drop trigger if exists afj_listing_stamp on public.afj_listings;create trigger afj_listing_stamp before insert on public.afj_listings for each row execute function public.afj_listing_stamp();
-- Pure screening rules: any concern routes to review, never an automatic fraud verdict.
create or replace function public.afj_listing_risks(p_title text,p_description text,p_price text,p_place text) returns text[] language plpgsql immutable set search_path='' as $$ declare r text[]:='{}'; s text:=lower(concat_ws(' ',p_title,p_description,p_price,p_place));begin
 if length(btrim(coalesce(p_description,'')))<60 or length(btrim(coalesce(p_place,'')))<2 then r:=array_append(r,'Insufficient details');end if;
 if s ~ '(https?://|www\.|[[:alnum:]_.%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}|[0-9][0-9 +()-]{7,}[0-9])' then r:=array_append(r,'External contact or link');end if;
 if s ~ '(upfront|advance fee|deposit|gift card|crypto|bitcoin|wire transfer|guaranteed return|processing fee|registration fee|passport|my number|bank account|whatsapp|telegram|line id|前払い|保証金|暗号資産|振込|手数料|身分証|マイナンバー)' then r:=array_append(r,'Payment, identity or off-platform risk');end if;
 return r;end $$;
create or replace function public.afj_screen_listing() returns trigger language plpgsql security definer set search_path='' as $$ declare r text[]; outcome text:='pending';begin
 if new.status<>'pending' then return new;end if;
 insert into public.afj_listing_submissions(listing_id,user_id,title_key) values(new.id,new.author_id,lower(btrim(new.title)));
 r:=public.afj_listing_risks(new.title,new.description,new.price,new.place);
 if not exists(select 1 from public.afj_trusted_publishers t join public.afj_verifications v using(user_id,category) where t.user_id=new.author_id and t.category=new.category and t.valid_until>now() and v.status='approved') then r:=array_append(r,'No current independent trust attestation');end if;
 if not exists(select 1 from auth.users where id=new.author_id and email_confirmed_at is not null and created_at<now()-interval '7 days') then r:=array_append(r,'Email not confirmed or account under 7 days old');end if;
 if exists(select 1 from public.afj_member_holds where user_id=new.author_id) then r:=array_append(r,'Account restricted');end if;
 if new.category='AfroJobs' then r:=array_append(r,'Employment listing requires human review');end if;
 if exists(select 1 from public.afj_reports a join public.afj_listings l on l.id=a.listing_id where l.author_id=new.author_id and not exists(select 1 from public.afj_reviewed_reports q where q.report_id=a.id)) or exists(select 1 from public.afj_content_reports where kind='profile' and target=new.author_id and not resolved) then r:=array_append(r,'Unresolved report');end if;
 if (select count(*) from public.afj_listing_submissions where user_id=new.author_id and created_at>now()-interval '24 hours')>3 then r:=array_append(r,'Daily listing review threshold');end if;
 if exists(select 1 from public.afj_listing_submissions where user_id=new.author_id and listing_id<>new.id and title_key=lower(btrim(new.title)) and created_at>now()-interval '30 days') then r:=array_append(r,'Possible duplicate');end if;
 if cardinality(r)=0 then outcome:='approved';update public.afj_listings set status='approved' where id=new.id;end if;
 insert into public.afj_listing_decisions(listing_id,outcome,reasons) values(new.id,outcome,case when cardinality(r)=0 then array['Trusted publisher; low-risk screening passed'] else r end);
 insert into public.afj_admin_log(actor,action,target,reason) values(null,'screen_listing',new.id::text,array_to_string(case when cardinality(r)=0 then array['Auto-approved'] else r end,'; '));return new;end $$;
drop trigger if exists afj_screen_listing on public.afj_listings;create trigger afj_screen_listing after insert on public.afj_listings for each row execute function public.afj_screen_listing();
-- New reports disable future automatic approvals until reviewed; do not auto-punish a reported user.
create or replace function public.afj_report_content(p_kind text,p_target uuid,p_reason text) returns void language plpgsql security definer set search_path='' as $$ begin
 if not public.afj_active_member() then raise exception 'Active account required';end if;
 if not (case p_kind when 'post' then exists(select 1 from public.afj_posts where id=p_target and public.afj_visible('post',id)) when 'comment' then exists(select 1 from public.afj_comments where id=p_target and public.afj_visible('comment',id) and public.afj_visible('post',post_id)) when 'profile' then exists(select 1 from public.profiles where id=p_target) when 'story' then exists(select 1 from public.stories where id=p_target and expires_at>now() and public.afj_visible('story',id)) when 'community' then exists(select 1 from public.communities where id=p_target and (privacy='public' or public.is_community_member(id))) when 'room_message' then exists(select 1 from public.afj_room_messages where id=p_target and public.is_community_member(community_id)) else false end) then raise exception 'Target unavailable';end if;
 perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text,18));if (select count(*) from public.afj_content_reports where reporter=auth.uid() and created_at>now()-interval '24 hours')>=20 then raise exception 'Daily report limit reached';end if;
 insert into public.afj_content_reports(reporter,kind,target,reason) values(auth.uid(),p_kind,p_target,btrim(p_reason));end $$;
create or replace function public.afj_listing_report_guard() returns trigger language plpgsql security definer set search_path='' as $$ begin
 if auth.uid() is not null then
  if not public.afj_active_member() or new.reporter_id<>auth.uid() then raise exception 'Active account required';end if;
  perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text,19));
  if not exists(select 1 from public.afj_listings l where l.id=new.listing_id and l.author_id<>auth.uid() and l.status='approved' and public.afj_verified(l.author_id,l.category)) then raise exception 'Listing unavailable';end if;
  if exists(select 1 from public.afj_reports where reporter_id=auth.uid() and listing_id=new.listing_id) then raise exception 'Listing already reported';end if;
  if (select count(*) from public.afj_reports where reporter_id=auth.uid() and created_at>now()-interval '24 hours')>=20 then raise exception 'Daily listing report limit reached';end if;new.created_at=now();
 end if;return new;end $$;
drop trigger if exists afj_listing_report_guard on public.afj_reports;create trigger afj_listing_report_guard before insert on public.afj_reports for each row execute function public.afj_listing_report_guard();
revoke all on function public.afj_listing_report_guard() from public,anon,authenticated;
-- Restricted administrator data access: no passwords, private messages, dating identity or coordinates.
create or replace function public.afj_admin_page(p_view text,p_offset integer default 0) returns jsonb language plpgsql security definer set search_path='' as $$ declare result jsonb; n integer:=greatest(0,least(coalesce(p_offset,0),1000000)); begin perform public.afj_admin_gate();
 case p_view
 when 'overview' then select jsonb_build_object('members',(select count(*) from public.profiles),'confirmed',(select count(*) from auth.users where email_confirmed_at is not null),'posts',(select count(*) from public.afj_posts),'messages',(select count(*) from public.afj_messages),'pending_publishers',(select count(*) from public.afj_verifications where status='pending'),'pending_listings',(select count(*) from public.afj_listings where status='pending'),'auto_approved',(select count(*) from public.afj_listing_decisions where outcome='approved'),'communities',(select count(*) from public.communities),'reports',(select count(*) from public.afj_content_reports where not resolved)+(select count(*) from public.afj_reports r where not exists(select 1 from public.afj_reviewed_reports q where q.report_id=r.id))) into result;
 when 'members' then select jsonb_agg(to_jsonb(x)) into result from (select p.id,p.display_name,p.created_at,u.email_confirmed_at is not null as confirmed,exists(select 1 from public.afj_member_holds h where h.user_id=p.id) as held,exists(select 1 from public.afj_admins a where a.user_id=p.id) as administrator from public.profiles p join auth.users u on u.id=p.id order by p.created_at desc,p.id limit 50 offset n)x;
 when 'publishers' then select jsonb_agg(to_jsonb(x)) into result from (select v.*,p.display_name,t.valid_until from public.afj_verifications v join public.profiles p on p.id=v.user_id left join public.afj_trusted_publishers t using(user_id,category) order by (v.status='pending') desc,v.created_at desc,v.user_id,v.category limit 50 offset n)x;
 when 'listings' then select jsonb_agg(to_jsonb(x)) into result from (select l.*,d.reasons from public.afj_listings l left join public.afj_listing_decisions d on d.listing_id=l.id order by (l.status='pending') desc,l.created_at desc,l.id limit 50 offset n)x;
 when 'posts' then select jsonb_agg(to_jsonb(x)) into result from (select p.id,p.author_id,p.body,p.created_at,not public.afj_visible('post',p.id) as hidden from public.afj_posts p order by p.created_at desc,p.id limit 50 offset n)x;
 when 'comments' then select jsonb_agg(to_jsonb(x)) into result from (select c.id,c.author_id,c.post_id,c.body,c.created_at,not public.afj_visible('comment',c.id) as hidden from public.afj_comments c order by c.created_at desc,c.id limit 50 offset n)x;
 when 'stories' then select jsonb_agg(to_jsonb(x)) into result from (select s.id,s.user_id,s.caption,s.created_at,s.expires_at,not public.afj_visible('story',s.id) as hidden from public.stories s order by s.created_at desc,s.id limit 50 offset n)x;
 when 'communities' then select jsonb_agg(to_jsonb(x)) into result from (select c.id,c.name,c.description,c.owner_id,c.privacy,c.created_at,not public.afj_visible('community',c.id) as hidden from public.communities c order by c.created_at desc,c.id limit 50 offset n)x;
 when 'reports' then select jsonb_agg(to_jsonb(x)) into result from (select * from (select id,reporter,kind,target,reason,resolved,created_at from public.afj_content_reports union all select r.id,r.reporter_id,'listing',r.listing_id,r.reason,exists(select 1 from public.afj_reviewed_reports q where q.report_id=r.id),r.created_at from public.afj_reports r) q order by resolved,created_at desc,id limit 50 offset n)x;
 when 'audit' then select jsonb_agg(to_jsonb(x)) into result from (select * from public.afj_admin_log order by id desc limit 50 offset n)x;
 else raise exception 'Unknown admin view';end case;return coalesce(result,'[]'::jsonb);end $$;
create or replace function public.afj_admin_action(p_action text,p_id uuid,p_category text,p_reason text) returns void language plpgsql security definer set search_path='' as $$ declare k text; r text:=btrim(coalesce(p_reason,''));begin perform public.afj_admin_gate();if length(r) not between 10 and 1000 then raise exception 'A meaningful reason (10–1000 characters) is required';end if;
 case p_action
 when 'hold_member' then if exists(select 1 from public.afj_admins where user_id=p_id) then raise exception 'Cannot restrict an administrator';end if;insert into public.afj_member_holds(user_id,reason) values(p_id,r) on conflict(user_id) do update set reason=excluded.reason;delete from public.afj_trusted_publishers where user_id=p_id;
 when 'release_member' then delete from public.afj_member_holds where user_id=p_id;
 when 'approve_publisher' then if not exists(select 1 from auth.users where id=p_id and email_confirmed_at is not null) or exists(select 1 from public.afj_member_holds where user_id=p_id) then raise exception 'Publisher must be confirmed and active';end if;update public.afj_verifications set status='approved' where user_id=p_id and category=p_category and status='pending';if not found then raise exception 'Pending application not found';end if;
 when 'reject_publisher' then update public.afj_verifications set status='rejected' where user_id=p_id and category=p_category;if not found then raise exception 'Application not found';end if;delete from public.afj_trusted_publishers where user_id=p_id and category=p_category;
 when 'trust_publisher' then if not exists(select 1 from public.afj_verifications where user_id=p_id and category=p_category and status='approved') or exists(select 1 from public.afj_member_holds where user_id=p_id) then raise exception 'Approved active publisher required';end if;insert into public.afj_trusted_publishers(user_id,category,evidence,valid_until) values(p_id,p_category,r,now()+interval '90 days') on conflict(user_id,category) do update set evidence=excluded.evidence,valid_until=excluded.valid_until;
 when 'untrust_publisher' then delete from public.afj_trusted_publishers where user_id=p_id and category=p_category;
 when 'approve_listing' then update public.afj_listings l set status='approved' where id=p_id and public.afj_verified(l.author_id,l.category) and not exists(select 1 from public.afj_member_holds where user_id=l.author_id);if not found then raise exception 'Listing unavailable or publisher is not active and verified';end if;
 when 'reject_listing' then update public.afj_listings set status='rejected' where id=p_id;if not found then raise exception 'Listing not found';end if;
 when 'hide_content','restore_content' then k:=p_category;if k not in ('post','comment','story','community','room_message') or k is null then raise exception 'Invalid content kind';end if;if p_action='hide_content' then insert into public.afj_hidden_content(kind,target,reason) values(k,p_id,r) on conflict(kind,target) do update set reason=excluded.reason;else delete from public.afj_hidden_content where kind=k and target=p_id;end if;
 when 'resolve_report' then if p_category='listing' then insert into public.afj_reviewed_reports(report_id) values(p_id) on conflict do nothing;else update public.afj_content_reports set resolved=true where id=p_id;if not found then raise exception 'Report not found';end if;end if;
 else raise exception 'Unknown admin action';end case;
 insert into public.afj_admin_log(actor,action,target,reason) values(auth.uid(),p_action,p_id::text||coalesce(' / '||p_category,''),r);end $$;
-- Limit access to SECURITY DEFINER entry points explicitly.
revoke all on function public.afj_admin_gate(),public.afj_write_guard(),public.afj_listing_stamp(),public.afj_screen_listing(),public.afj_listing_risks(text,text,text,text) from public,anon,authenticated;
revoke all on function public.afj_is_admin(),public.afj_active_member(),public.afj_visible(text,uuid),public.afj_report_content(text,uuid,text),public.afj_admin_page(text,integer),public.afj_admin_action(text,uuid,text,text) from public,anon,authenticated;
grant execute on function public.afj_is_admin(),public.afj_active_member(),public.afj_visible(text,uuid),public.afj_report_content(text,uuid,text),public.afj_admin_page(text,integer),public.afj_admin_action(text,uuid,text,text) to authenticated;
-- The member-only app has no anonymous community directory; prevent hidden community names from leaking through the old anonymous policy.
revoke select on public.communities from anon;
-- Protect existing security-definer discovery functions from held/unconfirmed accounts.
-- Also require active author for public commercial listings (owner can still review own rows).
drop policy if exists afj_listings_select on public.afj_listings;
create policy afj_listings_select on public.afj_listings for select to authenticated using (author_id=auth.uid() or (status='approved' and public.afj_verified(author_id,category)));
-- Harden verification helper so held publishers are not publicly listed.
create or replace function public.afj_verified(p_user uuid,p_category text) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.afj_verifications v join auth.users u on u.id=v.user_id where v.user_id=p_user and v.category=p_category and v.status='approved' and u.email_confirmed_at is not null) and not exists(select 1 from public.afj_member_holds where user_id=p_user) $$;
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
      and not exists(select 1 from public.afj_member_holds h where h.user_id=l.user_id)
      and exists(select 1 from auth.users u where u.id=l.user_id and u.email_confirmed_at is not null)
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

create or replace function public.afj_dating_discover() returns table(dating_id uuid,alias text,photo_path text,age integer,gender text,bio text,interests text,distance_band text,score integer,interested boolean,mutual boolean) language sql stable security definer set search_path='' as $$
with me as(select d.*,l.location as loc from public.afj_dating d left join public.member_private_locations l on l.user_id=d.user_id and l.updated_at>now()-interval '24 hours' and d.use_distance where d.user_id=auth.uid() and d.enabled and public.afj_active_member()), eligible as(select d.*,m.interests my_interests,m.user_id my_id,case when m.use_distance and d.use_distance and l.location is not null and m.loc is not null then extensions.st_distance(m.loc,l.location) end metres,m.radius my_radius from me m join public.afj_dating d on d.enabled and d.user_id<>m.user_id and d.age between m.min_age and m.max_age and m.age between d.min_age and d.max_age and (m.seeking='Anyone' or m.seeking=d.gender) and (d.seeking='Anyone' or d.seeking=m.gender) left join public.member_private_locations l on l.user_id=d.user_id and l.updated_at>now()-interval '24 hours' where not exists(select 1 from public.afj_member_holds h where h.user_id=d.user_id) and exists(select 1 from auth.users u where u.id=d.user_id and u.email_confirmed_at is not null) and not exists(select 1 from public.afj_dating_blocks b where (b.user_id=m.user_id and b.blocked_id=d.dating_id) or (b.user_id=d.user_id and b.blocked_id=m.dating_id)))
select e.dating_id,e.alias,e.photo_path,e.age,e.gender,e.bio,e.interests,case when metres is null then 'Distance not shared' when metres<10000 then 'Within 10 km' when metres<25000 then '10–25 km' when metres<50000 then '25–50 km' when metres<100000 then '50–100 km' else '100–250 km' end, (select count(distinct trim(x))::integer from unnest(string_to_array(lower(e.interests),',')) x where trim(x)<>'' and trim(x) in(select trim(y) from unnest(string_to_array(lower(e.my_interests),',')) y)),exists(select 1 from public.afj_dating_interests i where i.user_id=e.my_id and i.target_id=e.dating_id), exists(select 1 from public.afj_dating_interests i where i.user_id=e.user_id and i.target_id=(select m.dating_id from me m)) and exists(select 1 from public.afj_dating_interests i where i.user_id=e.my_id and i.target_id=e.dating_id) from eligible e where metres is null or metres<=least(e.radius,e.my_radius)*1000 order by 9 desc,case when metres is null then 6 when metres<10000 then 1 when metres<25000 then 2 when metres<50000 then 3 when metres<100000 then 4 else 5 end, e.dating_id limit 100 $$;

create or replace function public.is_community_member(p_community_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.afj_active_member() and public.afj_visible('community',p_community_id) and exists (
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
  select public.afj_active_member() and public.afj_visible('community',p_community_id) and exists (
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
  select public.afj_active_member() and public.afj_visible('community',p_community_id) and exists (
    select 1 from public.community_members cm
    where cm.community_id = p_community_id
      and cm.user_id = (select auth.uid())
      and cm.status = 'approved'
      and cm.role = 'owner'
  );
$$;


commit;
