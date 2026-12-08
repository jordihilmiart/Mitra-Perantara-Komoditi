-- Ensure all dashboard management permissions use the RLS-protected public admin allowlist.
drop policy if exists "Admins can insert products" on public.mpc_products;
create policy "Admins can insert products" on public.mpc_products
  for insert to authenticated
  with check (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())));
drop policy if exists "Admins can update products" on public.mpc_products;
create policy "Admins can update products" on public.mpc_products
  for update to authenticated
  using (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())));
drop policy if exists "Admins can delete products" on public.mpc_products;
create policy "Admins can delete products" on public.mpc_products
  for delete to authenticated
  using (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())));

drop policy if exists "Admins can read buyer inquiries" on public.mpc_inquiries;
create policy "Admins can read buyer inquiries" on public.mpc_inquiries
  for select to authenticated
  using (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())));
drop policy if exists "Admins can update buyer inquiries" on public.mpc_inquiries;
create policy "Admins can update buyer inquiries" on public.mpc_inquiries
  for update to authenticated
  using (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())));

drop policy if exists "Admins can read supplier offers" on public.mpc_supplier_offers;
create policy "Admins can read supplier offers" on public.mpc_supplier_offers
  for select to authenticated
  using (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())));
drop policy if exists "Admins can update supplier offers" on public.mpc_supplier_offers;
create policy "Admins can update supplier offers" on public.mpc_supplier_offers
  for update to authenticated
  using (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from public.mpc_admins a where a.user_id = (select auth.uid())));
