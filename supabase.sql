-- Santa Akter Multi-Agent foundation. Run in Supabase SQL Editor.
-- Keep SUPABASE_SERVICE_ROLE_KEY server-side only. Never expose it in a browser.
create extension if not exists pgcrypto;

create table if not exists public.agents (
  id uuid primary key default gen_random_uuid(),
  display_name text not null,
  email text unique,
  status text not null default 'active' check (status in ('active','disabled')),
  created_at timestamptz not null default now()
);

create table if not exists public.whatsapp_qr_sessions (
  id uuid primary key default gen_random_uuid(),
  agent_id uuid references public.agents(id) on delete set null,
  account_type text not null default 'individual' check (account_type in ('individual','shared')),
  user_name text not null,
  session_token text not null unique,
  status text not null default 'pending' check (status in ('pending','linked','expired','failed')),
  linked_jid text,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  linked_at timestamptz
);

alter table public.whatsapp_qr_sessions add column if not exists agent_id uuid references public.agents(id) on delete set null;
alter table public.whatsapp_qr_sessions add column if not exists account_type text not null default 'individual';

create index if not exists whatsapp_qr_sessions_agent_idx on public.whatsapp_qr_sessions(agent_id,status);
create index if not exists whatsapp_qr_sessions_expiry_idx on public.whatsapp_qr_sessions(expires_at);

create table if not exists public.whatsapp_accounts (
  id uuid primary key default gen_random_uuid(),
  agent_id uuid references public.agents(id) on delete set null,
  account_type text not null check (account_type in ('individual','shared')),
  provider text not null check (provider in ('baileys','meta_cloud_api')),
  display_name text not null,
  phone_number_id text,
  status text not null default 'disconnected' check (status in ('connected','disconnected','needs_attention')),
  created_at timestamptz not null default now()
);

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  whatsapp_account_id uuid not null references public.whatsapp_accounts(id) on delete cascade,
  assigned_agent_id uuid references public.agents(id) on delete set null,
  customer_wa_id text not null,
  status text not null default 'open' check (status in ('open','pending','closed')),
  last_message_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  direction text not null check (direction in ('inbound','outbound')),
  provider_message_id text,
  body text,
  created_at timestamptz not null default now()
);

create table if not exists public.activity_logs (
  id uuid primary key default gen_random_uuid(),
  agent_id uuid references public.agents(id) on delete set null,
  action text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.agents enable row level security;
alter table public.whatsapp_qr_sessions enable row level security;
alter table public.whatsapp_accounts enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.activity_logs enable row level security;
-- No anon/authenticated policies: server uses service-role key only.
