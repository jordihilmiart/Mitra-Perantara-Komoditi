-- Mitra Perantara Komoditi: catalog, buyer inquiries, supplier offers and admin access
create extension if not exists pgcrypto;

create schema if not exists private;

create table if not exists private.mpc_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table private.mpc_admins enable row level security;
drop policy if exists "Admins can read their own allowlist row" on private.mpc_admins;
create policy "Admins can read their own allowlist row"
  on private.mpc_admins for select to authenticated
  using ((select auth.uid()) = user_id);
grant usage on schema private to authenticated;
grant select on private.mpc_admins to authenticated;

create table if not exists public.mpc_products (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  category text not null check (category in ('solar','coal','fish')),
  name_id text not null,
  name_en text not null,
  description_id text not null default '',
  description_en text not null default '',
  availability_status text not null default 'Dalam proses konfirmasi'
    check (availability_status in ('Tersedia berdasarkan konfirmasi pemasok','Dalam proses konfirmasi','Tidak tersedia sementara')),
  is_active boolean not null default true,
  capacity_text text,
  source_location text,
  image_url text,
  specifications jsonb not null default '{}'::jsonb,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists mpc_products_active_sort_idx on public.mpc_products (is_active, sort_order);

create table if not exists public.mpc_inquiries (
  id uuid primary key default gen_random_uuid(),
  product_id uuid references public.mpc_products(id) on delete set null,
  product_name text not null,
  contact_name text not null,
  company_name text,
  whatsapp text not null,
  destination text,
  details jsonb not null default '{}'::jsonb,
  status text not null default 'Baru'
    check (status in ('Baru','Ditinjau','Diproses','Selesai','Ditolak')),
  created_at timestamptz not null default now()
);
create index if not exists mpc_inquiries_created_idx on public.mpc_inquiries (created_at desc);

create table if not exists public.mpc_supplier_offers (
  id uuid primary key default gen_random_uuid(),
  product_id uuid references public.mpc_products(id) on delete set null,
  product_name text not null,
  contact_name text not null,
  company_name text,
  whatsapp text not null,
  source_location text,
  capacity text,
  offered_price text,
  price_unit text,
  details jsonb not null default '{}'::jsonb,
  status text not null default 'Baru'
    check (status in ('Baru','Ditinjau','Diproses','Selesai','Ditolak')),
  created_at timestamptz not null default now()
);
create index if not exists mpc_supplier_offers_created_idx on public.mpc_supplier_offers (created_at desc);

alter table public.mpc_products enable row level security;
alter table public.mpc_inquiries enable row level security;
alter table public.mpc_supplier_offers enable row level security;

drop policy if exists "Public can read active products" on public.mpc_products;
create policy "Public can read active products" on public.mpc_products
  for select to anon, authenticated using (is_active = true);
drop policy if exists "Admins can read all products" on public.mpc_products;
create policy "Admins can read all products" on public.mpc_products
  for select to authenticated
  using (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())));
drop policy if exists "Admins can insert products" on public.mpc_products;
create policy "Admins can insert products" on public.mpc_products
  for insert to authenticated
  with check (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())));
drop policy if exists "Admins can update products" on public.mpc_products;
create policy "Admins can update products" on public.mpc_products
  for update to authenticated
  using (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())));
drop policy if exists "Admins can delete products" on public.mpc_products;
create policy "Admins can delete products" on public.mpc_products
  for delete to authenticated
  using (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())));

drop policy if exists "Visitors can submit buyer inquiries" on public.mpc_inquiries;
create policy "Visitors can submit buyer inquiries" on public.mpc_inquiries
  for insert to anon, authenticated with check (true);
drop policy if exists "Admins can read buyer inquiries" on public.mpc_inquiries;
create policy "Admins can read buyer inquiries" on public.mpc_inquiries
  for select to authenticated
  using (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())));
drop policy if exists "Admins can update buyer inquiries" on public.mpc_inquiries;
create policy "Admins can update buyer inquiries" on public.mpc_inquiries
  for update to authenticated
  using (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())));

drop policy if exists "Visitors can submit supplier offers" on public.mpc_supplier_offers;
create policy "Visitors can submit supplier offers" on public.mpc_supplier_offers
  for insert to anon, authenticated with check (true);
drop policy if exists "Admins can read supplier offers" on public.mpc_supplier_offers;
create policy "Admins can read supplier offers" on public.mpc_supplier_offers
  for select to authenticated
  using (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())));
drop policy if exists "Admins can update supplier offers" on public.mpc_supplier_offers;
create policy "Admins can update supplier offers" on public.mpc_supplier_offers
  for update to authenticated
  using (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from private.mpc_admins a where a.user_id = (select auth.uid())));

-- Explicit grants are required for the Data API on new projects/tables.
grant select on public.mpc_products to anon, authenticated;
grant insert, update, delete on public.mpc_products to authenticated;
grant insert on public.mpc_inquiries, public.mpc_supplier_offers to anon, authenticated;
grant select, update on public.mpc_inquiries, public.mpc_supplier_offers to authenticated;

insert into public.mpc_products
  (slug, category, name_id, name_en, description_id, description_en, availability_status, is_active, specifications, sort_order)
values
('solar-b40','solar','Solar Industri B40','Industrial Diesel B40','Penawaran mengikuti konfirmasi pemasok dan dokumen yang berlaku.','Supply is subject to supplier confirmation and applicable documentation.','Dalam proses konfirmasi',true,'{"unit":"liter"}'::jsonb,0),
('solar-b50','solar','Solar Industri B50','Industrial Diesel B50','Penawaran mengikuti konfirmasi pemasok dan dokumen yang berlaku.','Supply is subject to supplier confirmation and applicable documentation.','Dalam proses konfirmasi',true,'{"unit":"liter"}'::jsonb,1),
('coal-gar-4600','coal','Batubara GAR 4600','Coal GAR 4600','Parameter kualitas lain mengikuti dokumen pemasok.','Other quality parameters follow supplier documentation.','Dalam proses konfirmasi',true,'{"GAR":"4600"}'::jsonb,2),
('coal-gar-4200','coal','Batubara GAR 4200','Coal GAR 4200','Parameter kualitas lain mengikuti dokumen pemasok.','Other quality parameters follow supplier documentation.','Dalam proses konfirmasi',true,'{"GAR":"4200"}'::jsonb,3),
('ikan-kembung','fish','Ikan Kembung','Indian Mackerel','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,4),
('ikan-tongkol','fish','Ikan Tongkol','Mackerel Tuna','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,5),
('ikan-cakalang','fish','Ikan Cakalang','Skipjack Tuna','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,6),
('ikan-tuna','fish','Ikan Tuna','Tuna','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,7),
('ikan-tenggiri','fish','Ikan Tenggiri','Spanish Mackerel','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,8),
('ikan-kakap-merah','fish','Ikan Kakap Merah','Red Snapper','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,9),
('ikan-kakap-putih','fish','Ikan Kakap Putih (Barramundi)','Barramundi','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,10),
('ikan-kerapu','fish','Ikan Kerapu','Grouper','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,11),
('ikan-bawal-putih','fish','Ikan Bawal Putih','Silver Pomfret','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,12),
('ikan-bawal-hitam','fish','Ikan Bawal Hitam','Black Pomfret','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,13),
('ikan-kuwe','fish','Ikan Kuwe','Trevally','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,14),
('ikan-baronang','fish','Ikan Baronang','Rabbitfish','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,15),
('ikan-ekor-kuning','fish','Ikan Ekor Kuning','Yellowtail Fusilier','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,16),
('ikan-layang','fish','Ikan Layang','Indian Scad','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,17),
('ikan-selar','fish','Ikan Selar','Yellowstripe Scad','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,18),
('ikan-teri','fish','Ikan Teri','Anchovy','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,19),
('ikan-bandeng-laut','fish','Ikan Bandeng Laut','Milkfish','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,20),
('ikan-belanak','fish','Ikan Belanak','Mullet','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,21),
('ikan-layur','fish','Ikan Layur','Ribbonfish','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,22),
('ikan-kurisi','fish','Ikan Kurisi','Threadfin Bream','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,23),
('ikan-pari','fish','Ikan Pari','Stingray','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,24),
('ikan-manyung','fish','Ikan Manyung','Giant Sea Catfish','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,25),
('ikan-sembilang','fish','Ikan Sembilang','Eel-tail Catfish','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,26),
('ikan-lemuru','fish','Ikan Sarden (Lemuru)','Bali Sardinella','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,27),
('ikan-cucut','fish','Ikan Cucut','Shark','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,28),
('ikan-sebelah','fish','Ikan Sebelah','Flatfish','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,29),
('ikan-mata-goyang','fish','Ikan Mata Goyang (Swanggi)','Bigeye','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,30),
('ikan-kuniran','fish','Ikan Kuniran','Goatfish','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,31),
('ikan-biji-nangka','fish','Ikan Biji Nangka','Red Mullet','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,32),
('ikan-kakatua','fish','Ikan Kakatua','Parrotfish','Kondisi dan spesifikasi mengikuti penawaran pemasok.','Condition and specifications depend on supplier offers.','Dalam proses konfirmasi',true,'{"condition":"Sesuai jenis ikan dan penawaran pemasok"}'::jsonb,33)
on conflict (slug) do nothing;
