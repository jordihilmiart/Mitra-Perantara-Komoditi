-- Consolidate product SELECT policies and use the public, RLS-protected admin allowlist.
drop policy if exists "Admins can read all products" on public.mpc_products;
drop policy if exists "Public can read active products" on public.mpc_products;
create policy "Public and admins can read permitted products"
  on public.mpc_products for select to anon, authenticated
  using (
    is_active = true
    or exists (
      select 1 from public.mpc_admins a
      where a.user_id = (select auth.uid())
    )
  );
grant select on public.mpc_admins to anon, authenticated;
