-- policies.sql

-- Enable RLS on all tables
-- This ensures that by default, no data is accessible unless a policy allows it.
alter table organizations enable row level security;
alter table profiles enable row level security;
alter table documents enable row level security;
alter table reminders enable row level security;
alter table notification_logs enable row level security;

-- Helper function to get the current user's organization ID
-- This avoids repeating the subquery in every policy and makes them cleaner.
create or replace function get_auth_org_id()
returns uuid
language sql
security definer -- Runs with privileges of the creator (usually postgres) to access profiles safely
stable
as $$
  select org_id
  from profiles
  where id = auth.uid()
  limit 1;
$$;

-- 1. Organizations
-- Users can view their own organization.
create policy "Users can view their own organization"
on organizations for select
using ( id = get_auth_org_id() );

-- 2. Profiles
-- Users can view profiles that belong to the same organization.
create policy "Users can view members of their organization"
on profiles for select
using ( org_id = get_auth_org_id() );

-- Users can can update their own profile.
create policy "Users can update their own profile"
on profiles for update
using ( id = auth.uid() );

-- 3. Documents
-- Users can view/create/update/delete documents belonging to their organization.
create policy "Users can access organization documents"
on documents for all
using ( org_id = get_auth_org_id() )
with check ( org_id = get_auth_org_id() );

-- 4. Reminders
-- Reminders are child records of Documents.
-- We check if the related document belongs to the user's organization.
create policy "Users can access organization reminders"
on reminders for all
using (
  document_id in (
    select id from documents where org_id = get_auth_org_id()
  )
)
with check (
  document_id in (
    select id from documents where org_id = get_auth_org_id()
  )
);

-- 5. Notification Logs
-- Read-only visibility for the organization's logs.
-- Access is indirect via reminders -> documents -> organization.
create policy "Users can view organization logs"
on notification_logs for select
using (
  reminder_id in (
    select r.id
    from reminders r
    join documents d on r.document_id = d.id
    where d.org_id = get_auth_org_id()
  )
);
