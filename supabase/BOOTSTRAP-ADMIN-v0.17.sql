-- Run ONLY after v0.17-trust-admin.sql, in the trusted Supabase SQL editor.
-- Replace the placeholder with YOUR actual account UID from Authentication > Users.
-- The account must have confirmed email. No account receives admin automatically.
-- insert into public.afj_admins(user_id)
-- select id from auth.users where id='REPLACE_WITH_YOUR_UUID'::uuid and email_confirmed_at is not null
-- on conflict (user_id) do nothing;
-- Confirm the intended UID exists in the admin registry:
select user_id,created_at from public.afj_admins order by created_at;
-- To revoke admin later, edit and run the following commented line:
-- delete from public.afj_admins where user_id='REPLACE_WITH_ADMIN_UUID'::uuid;
