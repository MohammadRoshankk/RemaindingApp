-- schema.sql
-- Enables UUID generation
create extension if not exists "uuid-ossp";

-- 1. Organizations: The top-level tenant (multi-tenancy root)
create table organizations (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  created_at timestamptz default now()
);

-- 2. Profiles: Links built-in auth.users to an organization
-- Note: 'id' must match the ID from Supabase Auth
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  org_id uuid references organizations(id) on delete cascade not null,
  full_name text,
  role text check (role in ('admin', 'member')) default 'member',
  created_at timestamptz default now()
);

-- 3. Documents: The core items being tracked (contracts, licenses, etc.)
create table documents (
  id uuid primary key default uuid_generate_v4(),
  org_id uuid references organizations(id) on delete cascade not null,
  title text not null,
  file_path text, -- Stores the path in Supabase Storage
  expiry_date timestamptz not null,
  created_at timestamptz default now()
);

-- 4. Reminders: Specific future points in time to notify users
create table reminders (
  id uuid primary key default uuid_generate_v4(),
  document_id uuid references documents(id) on delete cascade not null,
  remind_at timestamptz not null,
  status text check (status in ('pending', 'sent', 'failed')) default 'pending',
  created_at timestamptz default now()
);

-- 5. Notification Logs: Audit trail of what was actually sent
create table notification_logs (
  id uuid primary key default uuid_generate_v4(),
  reminder_id uuid references reminders(id) on delete set null,
  sent_at timestamptz default now(),
  channel text check (channel in ('email', 'sms')),
  status text check (status in ('success', 'failure'))
);
