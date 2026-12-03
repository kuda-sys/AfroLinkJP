-- Run only selected statements in the SQL editor as project administrator.
-- First, review accounts and publisher applications; never approve blindly.
select id,display_name from public.profiles order by created_at desc;
select * from public.afj_verifications where status='pending' order by created_at;
select * from public.afj_listings where status='pending' order by created_at;
select * from public.afj_reports order by created_at desc;
-- Copy and edit the commented examples before running them individually.
-- update public.afj_verifications set status='approved' where user_id='REPLACE_WITH_VERIFIED_ACCOUNT_UUID' and category='AfroJobs' and status='pending';
-- update public.afj_verifications set status='rejected' where user_id='REPLACE_WITH_ACCOUNT_UUID' and category='AfroJobs';
-- update public.afj_listings set status='approved' where id='REPLACE_WITH_REVIEWED_LISTING_UUID' and public.afj_verified(author_id,category);
-- update public.afj_listings set status='rejected' where id='REPLACE_WITH_LISTING_UUID';
-- Existing six community cards were demo names, not real rows. Assign a real owner manually.
-- Replace the UUID below and uncomment this statement to seed the existing communities once.
/*
with owner as (select id from public.profiles where id='REPLACE_WITH_ADMIN_UUID'::uuid),
seed(name,description,category) as (values
('Zimbabweans in Japan','A home away from home. Share experiences, advice and opportunities.','Culture'),
('Africans in Tokyo','Meet people, share local tips and plan community activities.','City life'),
('African Professionals Japan','Career connections and professional growth.','Careers'),
('African Parents in Japan','A supportive space for families raising children in Japan.','Family'),
('African Food Lovers','Recipes, ingredients and food culture.','Food'),
('Africans in Nagano','Local connections, meetups and useful information.','Local'))
insert into public.communities(name,description,category,owner_id)
select s.name,s.description,s.category,o.id from seed s cross join owner o
where not exists (select 1 from public.communities c where lower(c.name)=lower(s.name));
*/
