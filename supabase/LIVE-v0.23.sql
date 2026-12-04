-- Additive migration for v0.23, after all v0.22 migrations. No existing records changed.
begin;
create table if not exists public.afj_live_sessions (
 id uuid primary key default gen_random_uuid(), community_id uuid not null unique references public.communities(id) on delete cascade,
 host_id uuid not null references auth.users(id) on delete cascade, created_at timestamptz not null default now());
create table if not exists public.afj_live_peers (
 id uuid primary key, session_id uuid not null references public.afj_live_sessions(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade, touched_at timestamptz not null default now(),
 audio boolean not null default false, video boolean not null default false,
 signal_window timestamptz not null default now(), signal_count int not null default 0, unique(session_id,user_id));
create table if not exists public.afj_live_signals (
 id bigint generated always as identity primary key, session_id uuid not null references public.afj_live_sessions(id) on delete cascade,
 sender uuid not null references public.afj_live_peers(id) on delete cascade,
 recipient uuid not null references public.afj_live_peers(id) on delete cascade,
 payload jsonb not null, created_at timestamptz not null default now());
create index if not exists afj_live_signal_recipient on public.afj_live_signals(recipient,id);
alter table public.afj_live_sessions enable row level security;
alter table public.afj_live_peers enable row level security;
alter table public.afj_live_signals enable row level security;
revoke all on public.afj_live_sessions, public.afj_live_peers, public.afj_live_signals from public, anon, authenticated;
-- One authenticated gateway, no direct client access to signaling or participant tables.
create or replace function public.afj_live_room(p_community uuid,p_action text,p_peer uuid default null,p_target uuid default null,p_payload jsonb default null,p_ack bigint[] default '{}',p_audio boolean default false,p_video boolean default false)
returns jsonb language plpgsql security definer set search_path='' as $$
declare uid uuid:=auth.uid(); s public.afj_live_sessions%rowtype; me public.afj_live_peers%rowtype; ts timestamptz:=clock_timestamp(); result jsonb; n int;
begin
 if not public.afj_active_member() or not public.is_community_member(p_community) or not public.afj_visible('community',p_community) then raise exception 'Approved active community membership required' using errcode='42501'; end if;
 if p_action not in ('status','start','join','poll','signal','leave','end') or p_action is null then raise exception 'Unknown live action';end if;
 -- Serialize changes per community, including the four-person limit.
 perform 1 from public.communities where id=p_community for update;
 if not found then raise exception 'Community unavailable';end if;
 select * into s from public.afj_live_sessions where community_id=p_community;
 if s.id is not null then
   delete from public.afj_live_peers p where p.session_id=s.id and (p.touched_at<ts-interval '35 seconds' or not exists(select 1 from public.community_members m join auth.users u on u.id=m.user_id where m.community_id=p_community and m.user_id=p.user_id and m.status='approved' and u.email_confirmed_at is not null) or exists(select 1 from public.afj_member_holds h where h.user_id=p.user_id));
   if not exists(select 1 from public.afj_live_peers where session_id=s.id and user_id=s.host_id) then delete from public.afj_live_sessions where id=s.id; s:=null;end if;
 end if;
 if p_action='status' then return jsonb_build_object('active',s.id is not null,'count',(select count(*) from public.afj_live_peers where session_id=s.id),'host',s.host_id,'capacity',4);end if;
 if p_action='start' then
   if s.id is not null then raise exception 'A live session already exists. Join it instead.';end if;
   if p_peer is null then raise exception 'Missing participant ID';end if;
   insert into public.afj_live_sessions(community_id,host_id) values(p_community,uid) returning * into s;
 elsif s.id is null then
   if p_action in ('leave','end') then return jsonb_build_object('active',false);end if;
   raise exception 'Live session has ended. Return to the community.';
 end if;
 if p_action in ('start','join') then
   if p_peer is null then raise exception 'Missing participant ID';end if;
   if exists(select 1 from public.afj_live_peers where session_id=s.id and user_id=uid) then raise exception 'Already joined on another tab or device. Leave it first or wait 35 seconds.';end if;
   if (select count(*) from public.afj_live_peers where session_id=s.id)>=4 then raise exception 'Live room is full (4 participants).';end if;
   insert into public.afj_live_peers(id,session_id,user_id,touched_at) values(p_peer,s.id,uid,ts);
 end if;
 select * into me from public.afj_live_peers where id=p_peer and session_id=s.id and user_id=uid;
 if p_action='end' and public.is_community_moderator(p_community) then delete from public.afj_live_sessions where id=s.id;return jsonb_build_object('active',false);end if;
 if me.id is null then
   if p_action='leave' then return jsonb_build_object('active',false);end if;
   raise exception 'Live participation expired or was removed' using errcode='42501';end if;
 if p_action='end' and uid<>s.host_id then raise exception 'Only the host or a community moderator may end the live session';end if;
 if p_action in ('leave','end') then
   if uid=s.host_id then delete from public.afj_live_sessions where id=s.id;else delete from public.afj_live_peers where id=me.id;end if;
   return jsonb_build_object('active',false);
 end if;
 if p_action='signal' then
   if p_target is null or p_target=me.id or not exists(select 1 from public.afj_live_peers where id=p_target and session_id=s.id) then raise exception 'Participant unavailable';end if;
   if p_payload is null or jsonb_typeof(p_payload)<>'object' or coalesce(p_payload->>'type','') not in ('offer','answer') or jsonb_typeof(p_payload->'sdp') is distinct from 'string' or octet_length(p_payload::text)>60000 then raise exception 'Invalid signaling message';end if;
   n:=case when me.signal_window<ts-interval '1 minute' then 0 else me.signal_count end;
   if n>=30 then raise exception 'Signaling limit reached';end if;
   update public.afj_live_peers set signal_count=n+1,signal_window=case when n=0 then ts else signal_window end where id=me.id;
   insert into public.afj_live_signals(session_id,sender,recipient,payload) values(s.id,me.id,p_target,p_payload);
   return jsonb_build_object('active',true);
 end if;
 if coalesce(cardinality(p_ack),0)>100 then raise exception 'Too many acknowledgements';end if;
 delete from public.afj_live_signals where recipient=me.id and id=any(p_ack);
 update public.afj_live_peers set touched_at=ts,audio=coalesce(p_audio,false),video=coalesce(p_video,false) where id=me.id;
 select jsonb_build_object('active',true,'session',s.id,'host',s.host_id,'peers',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'user_id',p.user_id,'name',coalesce(pr.display_name,'Member'),'audio',p.audio,'video',p.video) order by p.id) from public.afj_live_peers p left join public.profiles pr on pr.id=p.user_id where p.session_id=s.id),'[]'::jsonb),'signals',coalesce((select jsonb_agg(to_jsonb(q) order by q.id) from (select id,sender,payload from public.afj_live_signals where recipient=me.id order by id limit 100) q),'[]'::jsonb)) into result;
 return result;
end $$;
revoke all on function public.afj_live_room(uuid,text,uuid,uuid,jsonb,bigint[],boolean,boolean) from public, anon;
grant execute on function public.afj_live_room(uuid,text,uuid,uuid,jsonb,bigint[],boolean,boolean) to authenticated;
commit;
