-- gen_random_uuid() is built into Postgres 13+, but Supabase projects on
-- older forks may need pgcrypto; this is a no-op if it's already available.
create extension if not exists pgcrypto;

create table if not exists public.applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,

  company text not null,
  role text not null,

  status text not null default 'draft'
    check (status in ('draft', 'sent', 'followup', 'interview', 'offer', 'rejected')),
  type text not null default 'stage'
    check (type in ('stage', 'alternance', 'cdi', 'freelance')),

  source text not null default '',
  loc text not null default '',
  remote text not null default '',
  salary text not null default '',
  contact text not null default '',
  link text not null default '',
  notes text not null default '',

  priority integer not null default 3 check (priority in (1, 2, 3)),

  sent_at timestamptz,
  last_event_at timestamptz default now(),
  followup_date timestamptz,

  interview_stage text check (interview_stage in ('pending_date', 'pending_approval')),
  interview_date timestamptz,

  created_at timestamptz not null default now()
);

-- Safety net for tables created before this column existed.
alter table public.applications
  add column if not exists followup_date timestamptz;

create index if not exists applications_user_id_created_at_idx
  on public.applications (user_id, created_at desc);

alter table public.applications enable row level security;

create policy "Users can read their own applications"
on public.applications
for select
to authenticated
using (auth.uid() = user_id);

create policy "Users can insert their own applications"
on public.applications
for insert
to authenticated
with check (auth.uid() = user_id);

create policy "Users can update their own applications"
on public.applications
for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create policy "Users can delete their own applications"
on public.applications
for delete
to authenticated
using (auth.uid() = user_id);

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'applications'
  ) then
    alter publication supabase_realtime add table public.applications;
  end if;
end $$;
