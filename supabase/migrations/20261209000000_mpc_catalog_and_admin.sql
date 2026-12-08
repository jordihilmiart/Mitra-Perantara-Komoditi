-- Mitra Perantara Komoditi: catalog, inquiries, supplier offers, and admin access.
-- Apply only to a dedicated Supabase project for this website.
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table if not exists private.mpc_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
revoke all on private.mpc_admins from public, anon, authenticated;

create or replace function public.mpc_is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from private.mpc_admins a
    where a.user_id = (select auth.uid())
  );
$$;
revoke all on function public.mpc_is_admin() from public, anon;
grant execute on function public.mpc_is_admin() to authenticated;

create table if not exists public.mpc_products (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  category text not null check (category in ('solar','coal','fish')),
  name_id text not null,
  name_en text not null,
  description_id text not null default '',
  description_en text not null default '',
  specifications jsonb not null default '{}'::jsonb,
  availability_status text not null default 'Dalam proses konfirmasi'
    check (availability_status in ('Tersedia berdasarkan konfirmasi pemasok','Dalam proses konfirmasi','Tidak tersedia sementara')),
  capacity_text text not null default '',
  source_location text not null default '',
  image_url text not null default '',
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.mpc_inquiries (
  id uuid primary key default gen_random_uuid(),
  role text not null default 'buyer' check (role in ('buyer')),
  product_id uuid references public.mpc_products(id) on delete set null,
  product_name text not null,
  contact_name text not null,
  company_name text not null default '',
  whatsapp text not null,
  destination text not null default '',
  details jsonb not null default '{}'::jsonb,
  status text not null default 'Baru' check (status in ('Baru','Ditinjau','Diproses','Selesai','Ditolak')),
  created_at timestamptz not null default now()
);

create table if not exists public.mpc_supplier_offers (
  id uuid primary key default gen_random_uuid(),
  role text not null default 'supplier' check (role in ('supplier')),
  product_id uuid references public.mpc_products(id) on delete set null,
  product_name text not null,
  contact_name text not null,
  company_name text not null default '',
  whatsapp text not null,
  source_location text not null default '',
  capacity text not null default '',
  offered_price text not null default '',
  price_unit text not null default '',
  details jsonb not null default '{}'::jsonb,
  status text not null default 'Baru' check (status in ('Baru','Ditinjau','Diproses','Selesai','Ditolak')),
  created_at timestamptz not null default now()
);

alter table public.mpc_products enable row level security;
alter table public.mpc_inquiries enable row level security;
alter table public.mpc_supplier_offers enable row level security;

drop policy if exists "Public can view active MPC products" on public.mpc_products;
create policy "Public can view active MPC products"
on public.mpc_products for select to anon, authenticated
using (is_active = true or (select public.mpc_is_admin()));

drop policy if exists "Admins manage MPC products" on public.mpc_products;
create policy "Admins manage MPC products"
on public.mpc_products for all to authenticated
using ((select public.mpc_is_admin()))
with check ((select public.mpc_is_admin()));

drop policy if exists "Public can submit buyer inquiries" on public.mpc_inquiries;
create policy "Public can submit buyer inquiries"
on public.mpc_inquiries for insert to anon, authenticated
with check (role = 'buyer');

drop policy if exists "Admins manage buyer inquiries" on public.mpc_inquiries;
create policy "Admins manage buyer inquiries"
on public.mpc_inquiries for all to authenticated
using ((select public.mpc_is_admin()))
with check ((select public.mpc_is_admin()));

drop policy if exists "Public can submit supplier offers" on public.mpc_supplier_offers;
create policy "Public can submit supplier offers"
on public.mpc_supplier_offers for insert to anon, authenticated
with check (role = 'supplier');

drop policy if exists "Admins manage supplier offers" on public.mpc_supplier_offers;
create policy "Admins manage supplier offers"
on public.mpc_supplier_offers for all to authenticated
using ((select public.mpc_is_admin()))
with check ((select public.mpc_is_admin()));

grant select on public.mpc_products to anon, authenticated;
grant insert on public.mpc_inquiries, public.mpc_supplier_offers to anon, authenticated;
grant select, insert, update, delete on public.mpc_products, public.mpc_inquiries, public.mpc_supplier_offers to authenticated;

insert into public.mpc_products (slug,category,name_id,name_en,description_id,description_en,specifications,sort_order)
values
('solar-b40','solar','Solar Industri B40','Industrial Diesel B40','Penawaran mengikuti konfirmasi pemasok dan persyaratan dokumen yang berlaku.','Supply is subject to supplier confirmation and applicable documentation.','{"unit":"liter","price":"Harga berdasarkan permintaan"}',1),
('solar-b50','solar','Solar Industri B50','Industrial Diesel B50','Penawaran mengikuti konfirmasi pemasok dan persyaratan dokumen yang berlaku.','Supply is subject to supplier confirmation and applicable documentation.','{"unit":"liter","price":"Harga berdasarkan permintaan"}',2),
('coal-gar-4600','coal','Batubara GAR 4600','Coal GAR 4600','Parameter kualitas lainnya mengikuti dokumen pemasok.','Other quality parameters are subject to supplier documentation.','{"GAR":"4600","other_parameters":"Mengikuti dokumen pemasok"}',3),
('coal-gar-4200','coal','Batubara GAR 4200','Coal GAR 4200','Parameter kualitas lainnya mengikuti dokumen pemasok.','Other quality parameters are subject to supplier documentation.','{"GAR":"4200","other_parameters":"Mengikuti dokumen pemasok"}',4),
('ikan-kembung','fish','Ikan Kembung','Indian Mackerel','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',10),
('ikan-tongkol','fish','Ikan Tongkol','Mackerel Tuna','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',11),
('ikan-cakalang','fish','Ikan Cakalang','Skipjack Tuna','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',12),
('ikan-tuna','fish','Ikan Tuna','Tuna','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',13),
('ikan-tenggiri','fish','Ikan Tenggiri','Spanish Mackerel','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',14),
('ikan-kakap-merah','fish','Ikan Kakap Merah','Red Snapper','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',15),
('ikan-kakap-putih','fish','Ikan Kakap Putih (Barramundi)','Barramundi','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',16),
('ikan-kerapu','fish','Ikan Kerapu','Grouper','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',17),
('ikan-bawal-putih','fish','Ikan Bawal Putih','Silver Pomfret','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',18),
('ikan-bawal-hitam','fish','Ikan Bawal Hitam','Black Pomfret','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',19),
('ikan-kuwe','fish','Ikan Kuwe','Trevally','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',20),
('ikan-baronang','fish','Ikan Baronang','Rabbitfish','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',21),
('ikan-ekor-kuning','fish','Ikan Ekor Kuning','Yellowtail Fusilier','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',22),
('ikan-layang','fish','Ikan Layang','Indian Scad','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',23),
('ikan-selar','fish','Ikan Selar','Yellowstripe Scad','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',24),
('ikan-teri','fish','Ikan Teri','Anchovy','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',25),
('ikan-bandeng-laut','fish','Ikan Bandeng Laut','Milkfish','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',26),
('ikan-belanak','fish','Ikan Belanak','Mullet','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',27),
('ikan-layur','fish','Ikan Layur','Ribbonfish','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',28),
('ikan-kurisi','fish','Ikan Kurisi','Threadfin Bream','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',29),
('ikan-pari','fish','Ikan Pari','Stingray','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',30),
('ikan-manyung','fish','Ikan Manyung','Giant Sea Catfish','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',31),
('ikan-sembilang','fish','Ikan Sembilang','Eel-tail Catfish','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',32),
('ikan-lemuru','fish','Ikan Sarden (Lemuru)','Bali Sardinella','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',33),
('ikan-cucut','fish','Ikan Cucut','Shark','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',34),
('ikan-sebelah','fish','Ikan Sebelah','Flatfish','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',35),
('ikan-mata-goyang','fish','Ikan Mata Goyang (Swanggi)','Bigeye','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',36),
('ikan-kuniran','fish','Ikan Kuniran','Goatfish','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',37),
('ikan-biji-nangka','fish','Ikan Biji Nangka','Red Mullet','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',38),
('ikan-kakatua','fish','Ikan Kakatua','Parrotfish','Kondisi dan spesifikasi berdasarkan penawaran pemasok.','Condition and specifications depend on supplier offers.','{"condition":"Sesuai penawaran pemasok"}',39)
on conflict (slug) do nothing;
