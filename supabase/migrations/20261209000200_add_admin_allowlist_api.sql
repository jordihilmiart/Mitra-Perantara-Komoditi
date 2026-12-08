-- MPC admin allowlist: authenticated user can verify only their own admin registration.
create table if not exists public.mpc_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.mpc_admins enable row level security;
drop policy if exists "Admins can verify their own account" on public.mpc_admins;
create policy "Admins can verify their own account"
  on public.mpc_admins for select to authenticated
  using ((select auth.uid()) = user_id);
revoke all on public.mpc_admins from anon, authenticated;
grant select on public.mpc_admins to authenticated;
