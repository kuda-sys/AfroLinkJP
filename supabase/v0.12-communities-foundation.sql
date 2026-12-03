-- AfroLinkJP v0.12 — Communities foundation
-- Additive migration. Run AFTER schema.sql and v0.10-location-stories.sql.
-- Creates community records and membership only. Posts/comments/reactions are later phases.

begin;

create table if not exists public.communities (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 3 and 80),
  description text not null default '' check (char_length(description) <= 2000),
  category text not null default 'General' check (char_length(category) between 1 and 60),
  cover_url text,
  icon_url text,
  privacy text not null default 'public' check (privacy in ('public', 'private')),
  discoverable boolean not null default true,
  rules text not null default '' check (char_length(rules) <= 5000),
  owner_id uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists communities_created_at_idx on public.communities (created_at desc);
create index if not exists communities_category_idx on public.communities (category);
create index if not exists communities_discoverable_idx on public.communities (discoverable, privacy);
create index if not exists communities_owner_idx on public.communities (owner_id);

create table if not exists public.community_members (
  id uuid primary key default gen_random_uuid(),
  community_id uuid not null references public.communities(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'admin', 'moderator', 'member')),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected', 'banned', 'left')),
  requested_at timestamptz not null default now(),
  approved_at timestamptz,
  updated_at timestamptz not null default now(),
  unique (community_id, user_id)
);

create index if not exists community_members_user_status_idx on public.community_members (user_id, status);
create index if not exists community_members_community_status_idx on public.community_members (community_id, status);
create index if not exists community_members_community_role_idx on public.community_members (community_id, role);

-- Security-definer helpers avoid recursive RLS checks on community_members.
create or replace function public.is_community_member(p_community_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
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
  select exists (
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
  select exists (
    select 1 from public.community_members cm
    where cm.community_id = p_community_id
      and cm.user_id = (select auth.uid())
      and cm.status = 'approved'
      and cm.role = 'owner'
  );
$$;

revoke all on function public.is_community_member(uuid) from public;
revoke all on function public.is_community_moderator(uuid) from public;
revoke all on function public.is_community_owner(uuid) from public;
grant execute on function public.is_community_member(uuid) to authenticated;
grant execute on function public.is_community_moderator(uuid) to authenticated;
grant execute on function public.is_community_owner(uuid) to authenticated;

-- A creator is automatically recorded as the community owner.
create or replace function public.add_community_owner_membership()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.community_members
    (community_id, user_id, role, status, approved_at)
  values
    (new.id, new.owner_id, 'owner', 'approved', now())
  on conflict (community_id, user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists communities_add_owner_membership on public.communities;
create trigger communities_add_owner_membership
after insert on public.communities
for each row execute function public.add_community_owner_membership();

-- Owner identity cannot be changed through ordinary client updates.
create or replace function public.prevent_community_owner_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.owner_id is distinct from old.owner_id then
    raise exception 'Community ownership cannot be changed through this operation';
  end if;
  return new;
end;
$$;

drop trigger if exists communities_owner_immutable on public.communities;
create trigger communities_owner_immutable
before update of owner_id on public.communities
for each row execute function public.prevent_community_owner_change();

alter table public.communities enable row level security;
alter table public.community_members enable row level security;

revoke all on public.communities from anon, authenticated;
revoke all on public.community_members from anon, authenticated;
grant select on public.communities to anon, authenticated;
grant insert, update, delete on public.communities to authenticated;
grant select, insert, update, delete on public.community_members to authenticated;

-- Public communities are readable by everyone. Discoverable private communities
-- expose their directory listing only; their member-only content is not created here.
-- Non-discoverable private communities are visible only to approved members.
drop policy if exists communities_directory_read on public.communities;
create policy communities_directory_read
on public.communities for select
to anon, authenticated
using (
  (privacy = 'public')
  or (discoverable = true)
  or (auth.uid() is not null and public.is_community_member(id))
);

drop policy if exists communities_create_self on public.communities;
create policy communities_create_self
on public.communities for insert
to authenticated
with check (owner_id = (select auth.uid()));

drop policy if exists communities_update_moderators on public.communities;
create policy communities_update_moderators
on public.communities for update
to authenticated
using (public.is_community_moderator(id))
with check (public.is_community_moderator(id));

drop policy if exists communities_delete_owner on public.communities;
create policy communities_delete_owner
on public.communities for delete
to authenticated
using (owner_id = (select auth.uid()));

-- Membership identity and the owner role cannot be reassigned by a client update.
create or replace function public.protect_community_membership_identity()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.community_id is distinct from old.community_id
     or new.user_id is distinct from old.user_id
     or (old.role = 'owner' and new.role <> 'owner')
     or (old.role <> 'owner' and new.role = 'owner') then
    raise exception 'Community membership identity and ownership are protected';
  end if;
  return new;
end;
$$;

drop trigger if exists community_members_identity_immutable on public.community_members;
create trigger community_members_identity_immutable
before update on public.community_members
for each row execute function public.protect_community_membership_identity();

-- A user may see their own membership record. Approved members may see the
-- approved member directory for their community. Moderators can see all requests.
drop policy if exists community_members_read on public.community_members;
create policy community_members_read
on public.community_members for select
to authenticated
using (
  user_id = (select auth.uid())
  or (status = 'approved' and public.is_community_member(community_id))
  or public.is_community_moderator(community_id)
);

-- Public communities join immediately; private communities create a pending request.
-- Clients cannot choose their own role or membership status.
drop policy if exists community_members_request_join on public.community_members;
create policy community_members_request_join
on public.community_members for insert
to authenticated
with check (
  user_id = (select auth.uid())
  and role = 'member'
  and status = case
    when exists (
      select 1 from public.communities c
      where c.id = community_id and c.privacy = 'public'
    ) then 'approved'
    else 'pending'
  end
  and approved_at is null
);

-- Only approved community moderators can approve/reject requests or change
-- member/moderator roles. Owner assignment is reserved for the creation trigger.
drop policy if exists community_members_moderator_update on public.community_members;
create policy community_members_moderator_update
on public.community_members for update
to authenticated
using (public.is_community_moderator(community_id))
with check (
  public.is_community_moderator(community_id)
  and role in ('moderator', 'member', 'admin')
  and (role <> 'admin' or public.is_community_owner(community_id))
);

-- Members may leave voluntarily. Moderators may remove non-owner memberships.
drop policy if exists community_members_leave_or_remove on public.community_members;
create policy community_members_leave_or_remove
on public.community_members for delete
to authenticated
using (
  (user_id = (select auth.uid()) and role <> 'owner')
  or (public.is_community_moderator(community_id) and role <> 'owner')
);

commit;

-- After running this migration, verify with:
-- select table_name from information_schema.tables
-- where table_schema = 'public' and table_name in ('communities','community_members');
