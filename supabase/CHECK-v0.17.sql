-- Read-only checks. Run in the SQL editor before and after migration.
-- These aggregate counts do not reveal passwords, email addresses or message content.
select 'accounts' as item,count(*) as records from auth.users
union all select 'confirmed accounts',count(*) from auth.users where email_confirmed_at is not null
union all select 'profiles',count(*) from public.profiles
union all select 'settings',count(*) from public.user_settings
union all select 'posts',count(*) from public.afj_posts
union all select 'comments',count(*) from public.afj_comments
union all select 'follows',count(*) from public.afj_follows
union all select 'messages',count(*) from public.afj_messages
union all select 'dating profiles',count(*) from public.afj_dating
union all select 'communities',count(*) from public.communities
union all select 'listings',count(*) from public.afj_listings;
select id,public,file_size_limit from storage.buckets where id in ('profile-media','story-media','feed-media','dating-media') order by id;
select count(*) as accounts_without_profiles from auth.users u where not exists(select 1 from public.profiles p where p.id=u.id);
select count(*) as accounts_without_settings from auth.users u where not exists(select 1 from public.user_settings s where s.user_id=u.id);
