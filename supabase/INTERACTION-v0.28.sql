begin;
create table if not exists public.afj_notifications(id bigint generated always as identity primary key, recipient uuid not null references public.profiles(id) on delete cascade, actor uuid not null references public.profiles(id) on delete cascade, kind text not null, target uuid not null, created_at timestamptz not null default now(), read_at timestamptz);
alter table public.afj_notifications enable row level security;
revoke all on public.afj_notifications from public,anon,authenticated;
grant select,update(read_at) on public.afj_notifications to authenticated;
drop policy if exists afj_notice_read on public.afj_notifications;
create policy afj_notice_read on public.afj_notifications for select to authenticated using(recipient=auth.uid() and public.afj_active_member());
drop policy if exists afj_notice_update on public.afj_notifications;
create policy afj_notice_update on public.afj_notifications for update to authenticated using(recipient=auth.uid() and public.afj_active_member()) with check(recipient=auth.uid() and public.afj_active_member());
create index if not exists afj_notice_recipient on public.afj_notifications(recipient,created_at desc);
create or replace function public.afj_notice_event() returns trigger language plpgsql security definer set search_path='' as $$ declare who uuid; dest uuid; item uuid; k text; begin
case tg_table_name
when 'afj_likes' then who:=new.user_id; item:=new.post_id; k:='like'; select author_id into dest from public.afj_posts where id=item;
when 'afj_comments' then who:=new.author_id; item:=new.post_id; k:='comment'; select author_id into dest from public.afj_posts where id=item; if new.parent_id is not null then select author_id into dest from public.afj_comments where id=new.parent_id; k:='reply'; end if;
when 'afj_follows' then who:=new.follower_id; dest:=new.following_id; item:=who; k:='follow';
when 'afj_posts' then if new.repost_id is null then return new; end if; who:=new.author_id; item:=new.repost_id; k:='repost'; select author_id into dest from public.afj_posts where id=item;
else return new; end case;
if dest is not null and dest<>who then insert into public.afj_notifications(recipient,actor,kind,target) values(dest,who,k,item); end if; return new; end $$;
revoke all on function public.afj_notice_event() from public,anon,authenticated;
do $$ declare t text; begin foreach t in array array['afj_likes','afj_comments','afj_follows','afj_posts'] loop execute format('drop trigger if exists afj_notice_event on public.%I',t); execute format('create trigger afj_notice_event after insert on public.%I for each row execute function public.afj_notice_event()',t); end loop; end $$;
create or replace function public.afj_start_message(p_recipient uuid,p_body text,p_post uuid default null) returns uuid language plpgsql security definer set search_path='' as $$ declare me uuid:=auth.uid(); t public.afj_threads%rowtype; begin
if not public.afj_active_member() or p_recipient=me or p_recipient is null or (length(btrim(coalesce(p_body,'')))=0 and p_post is null) then raise exception 'Invalid recipient'; end if;
if not exists(select 1 from auth.users where id=p_recipient and email_confirmed_at is not null) or exists(select 1 from public.afj_member_holds where user_id=p_recipient) then raise exception 'Recipient unavailable'; end if;
perform pg_advisory_xact_lock(hashtext(me::text));
if (select count(*) from public.afj_messages where sender_id=me and created_at>now()-interval '1 minute')>=30 then raise exception 'Please wait before sending more messages'; end if;
insert into public.afj_threads(initiator,recipient,status) values(me,p_recipient,'accepted') on conflict do nothing;
select * into t from public.afj_threads where least(initiator,recipient)=least(me,p_recipient) and greatest(initiator,recipient)=greatest(me,p_recipient) for update;
if t.status='declined' then raise exception 'Conversation unavailable'; end if;
update public.afj_threads set status='accepted' where id=t.id and status='pending';
insert into public.afj_messages(thread_id,sender_id,body,post_id) values(t.id,me,btrim(coalesce(p_body,'')),p_post);return t.id;end $$;
update public.afj_threads set status='accepted' where status='pending';
commit;
