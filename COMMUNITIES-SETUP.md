# AfroLinkJP Communities — Foundation Setup

This is the first Communities database migration. It creates only:

- `public.communities`
- `public.community_members`

It also installs Row Level Security policies and helper functions for directory visibility, membership and moderation permissions. The creator is automatically recorded as the community owner. Public communities grant immediate membership; private communities create pending requests. Posts, comments, reactions, events and media are intentionally not included yet.

## Before you run it

1. Keep a copy of your current working AfroLinkJP project and database state.
2. Open the Supabase project used by AfroLinkJP.
3. Open **SQL Editor** and create a new query.
4. Open `supabase/v0.12-communities-foundation.sql` from this ZIP.
5. Copy the entire SQL file into the SQL Editor.
6. Click **Run** once and wait for the result.

This migration is additive and does not modify the existing `profiles`, `user_settings`, stories or location tables. It expects the existing Stage 2 account schema to have already been installed, because it references `auth.users`.

## Verify the migration

Run this query in Supabase SQL Editor:

```sql
select table_name
from information_schema.tables
where table_schema = 'public'
  and table_name in ('communities', 'community_members')
order by table_name;
```

Expected result: two rows — `communities` and `community_members`.

Then run:

```sql
select tablename, rowsecurity
from pg_tables
where schemaname = 'public'
  and tablename in ('communities', 'community_members')
order by tablename;
```

Expected result: both tables have `rowsecurity = true`.

## Important

- Do not rerun the original Stage 2 schema.
- Do not run the v0.10 location/stories migration again.
- Do not paste or share a Supabase `service_role` or secret key.
- Do not manually create tables; this migration creates them.
- The current website UI is not connected to these tables yet. That is the next application-integration step after the SQL migration is confirmed.
