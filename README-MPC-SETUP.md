# Mitra Perantara Komoditi — katalog dan admin

Website ini tetap berupa static site untuk Cloudflare Pages/Workers. File publik:
- `public/index.html`: katalog bilingual, detail produk, formulir pembeli/pemasok.
- `public/admin.html`: dashboard login, kelola katalog, tinjau pengajuan pembeli dan penawaran pemasok.
- `public/config.js`: URL proyek Supabase dan publishable key (boleh ada di browser; jangan pernah memasukkan secret/service_role key).
- `supabase/migrations/20261209000000_mpc_catalog_and_admin.sql`: skema tabel, RLS, dan seed 34 produk.

## Penting: gunakan proyek Supabase khusus

Jangan gunakan proyek Supabase lain yang sudah ada untuk aplikasi berbeda. Buat proyek baru khusus Mitra Perantara Komoditi setelah organisasi dan biaya disetujui.

## Langkah konfigurasi setelah proyek Supabase khusus dibuat

1. Jalankan SQL migration di atas melalui Supabase SQL Editor.
2. Di Supabase Authentication, buat akun admin dengan email dan password milik pengelola.
3. Salin UUID user admin dari Authentication > Users.
4. Jalankan SQL berikut di SQL Editor dengan UUID akun admin:
   ```sql
   insert into private.mpc_admins (user_id)
   values ('GANTI_DENGAN_UUID_USER_ADMIN');
   ```
5. Ambil Project URL dan publishable key dari Project Settings > API Keys.
6. Isi `public/config.js`:
   ```js
   window.MPC_CONFIG = {
     supabaseUrl: "https://PROJECT_REF.supabase.co",
     supabasePublishableKey: "sb_publishable_..."
   };
   ```
   Publishable key aman untuk dipakai di browser karena akses dibatasi RLS. Jangan pernah memakai secret key atau service_role key di file publik.
7. Deploy preview branch dan uji:
   - Pengunjung tanpa login hanya dapat melihat produk aktif.
   - Pengunjung dapat mengirim pengajuan pembeli dan penawaran pemasok.
   - Akun admin yang terdaftar dapat mengubah katalog dan membaca pengajuan/penawaran.
   - Harga pemasok tidak dapat dibaca oleh pengunjung publik.
8. Setelah seluruh pengujian lolos, gabungkan branch ke main untuk rilis.

## Perilaku formulir

Formulir menyiapkan pesan WhatsApp ke nomor resmi Mitra Perantara Komoditi. Setelah Supabase dikonfigurasi, data juga disimpan ke database sebelum WhatsApp dibuka. Tanpa konfigurasi database, formulir hanya meneruskan informasi melalui WhatsApp dan tidak menyimpan catatan ke dashboard.

Foto katalog saat ini bersifat ilustrasi kategori. Perbarui URL foto produk melalui admin dengan foto yang disetujui dan sesuai pemasok. Jangan menganggap foto sebagai bukti ketersediaan stok.
