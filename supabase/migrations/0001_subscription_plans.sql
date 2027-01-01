-- REFERENCE SCHEMA ONLY. Do not apply to the live Tutor's Desk project
-- (vxexidxdoghdmzvkvgqk), which already has subscription_plans, profiles,
-- RLS hardening, and bKash replay protection. Use this file only as the
-- starting schema for a fresh পাঠদান Supabase project.

-- Live plan tiers and prices. The app reads these rows; prices are never
-- hardcoded in the client. Writes are restricted to the service role.

create table if not exists public.subscription_plans (
  id text primary key,
  display_name text not null,
  display_name_bn text not null,
  price_bdt integer not null check (price_bdt >= 0),
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.subscription_plans enable row level security;

drop policy if exists "plans readable by authenticated" on public.subscription_plans;
create policy "plans readable by authenticated"
  on public.subscription_plans
  for select
  to authenticated
  using (is_active);

-- Profiles: one row per auth user, owner-only access.
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '',
  school_or_coaching text,
  phone text,
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists "profiles owner select" on public.profiles;
create policy "profiles owner select"
  on public.profiles for select to authenticated
  using ((select auth.uid()) = id);

drop policy if exists "profiles owner update" on public.profiles;
create policy "profiles owner update"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

drop policy if exists "profiles owner insert" on public.profiles;
create policy "profiles owner insert"
  on public.profiles for insert to authenticated
  with check ((select auth.uid()) = id);
