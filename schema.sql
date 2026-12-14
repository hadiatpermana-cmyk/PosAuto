-- Storedigital POS - schema 001 (aman dijalankan berulang)
create extension if not exists pgcrypto;

create table if not exists public.schema_migrations (version text primary key, applied_at timestamptz default now());
create table if not exists public.app_meta (key text primary key, value text);

create table if not exists public.toko (
  id text primary key default upper(substr(md5(random()::text), 1, 8)),
  nama_toko text not null, kontak_toko text, alamat text,
  warna_tema text default '#3498db', ukuran_kertas text, peringatan_stok text, footer_struk text,
  logo_url text, is_active boolean default true, lihat_keuangan boolean default true,
  created_at timestamptz default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  toko_id text references public.toko(id), nama_lengkap text,
  role text not null default 'karyawan', created_at timestamptz default now()
);

-- ===== Helper keamanan =====
create or replace function public.my_toko_id() returns text language sql stable security definer set search_path = public
as $$ select toko_id from public.profiles where id = auth.uid() $$;
create or replace function public.my_role() returns text language sql stable security definer set search_path = public
as $$ select role from public.profiles where id = auth.uid() $$;

create table if not exists public.store_page_permissions (
  store_id text references public.toko(id) on delete cascade, page_id text, is_active boolean default true,
  primary key (store_id, page_id)
);

create table if not exists public.agen (
  id text primary key, toko_id text not null references public.toko(id), nama_agen text not null,
  tipe_agen text, no_hp text, alamat text, saldo_bon numeric default 0, created_at timestamptz default now()
);

create table if not exists public.barang (
  id text primary key, toko_id text not null references public.toko(id), kode_barang text, nama_barang text not null,
  kategori text, supplier text, harga_beli_dasar numeric default 0, satuan_jenis text default 'pcs',
  isi_pack numeric default 1, isi_pcs numeric default 1, stok_minimum numeric default 0, stok_sekarang numeric default 0,
  created_at timestamptz default now()
);

create table if not exists public.harga_agen (
  id text primary key, toko_id text not null references public.toko(id), agen_id text, barang_id text,
  harga_bal numeric default 0, harga_pack numeric default 0, harga_pcs numeric default 0, created_at timestamptz default now()
);

create table if not exists public.pembelian_header (
  id text primary key, toko_id text not null references public.toko(id), no_pb text, supplier text, agen_id text,
  total_qty numeric default 0, total_rupiah numeric default 0, bayar_cash numeric default 0, bayar_transfer numeric default 0,
  sisa_bon numeric default 0, created_at timestamptz default now(), unique (toko_id, no_pb)
);

create table if not exists public.pembelian_detail (
  id text primary key, toko_id text not null references public.toko(id), no_pb text, barang_id text,
  qty numeric default 0, satuan text, status text, harga_satuan numeric default 0, subtotal numeric default 0,
  created_at timestamptz default now()
);

create table if not exists public.stok_keluar_bahan (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id), barang_id text,
  nama_barang text, qty numeric default 0, kategori text, catatan text, tanggal date, created_at timestamptz default now()
);

create table if not exists public.transaksi_pengiriman (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id), no_nota text,
  nama_agen text, tanggal date, driver_1 text, driver_2 text, plat_nomor text,
  total_kirim numeric default 0, total_retur numeric default 0, bon_lama numeric default 0, ongkir numeric default 0,
  bayar_cash numeric default 0, bayar_transfer numeric default 0, sisa_akhir numeric default 0,
  created_at timestamptz default now(), unique (toko_id, no_nota)
);

create table if not exists public.transaksi_pengiriman_detail (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id), no_nota text,
  nama_barang text, qty numeric default 0, satuan text, tipe text, harga_satuan numeric default 0, subtotal numeric default 0,
  created_at timestamptz default now()
);

create table if not exists public.karyawan (
  id text primary key default gen_random_uuid()::text, toko_id text not null references public.toko(id),
  nama_karyawan text not null, bagian text, aktif boolean not null default true, created_at timestamptz default now()
);

create table if not exists public.kendaraan (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id),
  plat_nomor text not null, jenis_kendaraan text, created_at timestamptz default now()
);

create table if not exists public.pesanan_pending (
  id text primary key default gen_random_uuid()::text, toko_id text not null references public.toko(id),
  nama_pelanggan text, keranjang_json jsonb, nama_karyawan text, created_at timestamptz default now()
);

-- DUGAAN: halaman buku_kas.html belum dikirim. Sesuaikan kolomnya bila perlu.
create table if not exists public.kas_manual (
  id text primary key default gen_random_uuid()::text, toko_id text not null references public.toko(id),
  tanggal timestamptz default now(), jenis text, kategori_kas text default 'ADMIN',
  jumlah numeric default 0, keterangan text, created_at timestamptz default now()
);

-- Laporan setoran driver (upsert onConflict no_nota). toko_id otomatis dari profil bila tidak dikirim.
create table if not exists public.rekap_laporan_driver (
  id bigint generated always as identity primary key, toko_id text default public.my_toko_id() references public.toko(id),
  no_nota text unique, nama_agen text, nama_driver text, driver_2 text, plat_nomor text, km_input numeric default 0,
  uang_jalan numeric default 0, uang_bbm numeric default 0, uang_bongkar numeric default 0, lain_lain numeric default 0,
  ket_lain_lain text, sumber_agen text, created_at timestamptz default now()
);

create table if not exists public.monitoring_kendaraan (
  id bigint generated always as identity primary key, toko_id text default public.my_toko_id() references public.toko(id),
  plat_nomor text not null, nama_unit text, km_saat_ini numeric default 0, created_at timestamptz default now(),
  unique (toko_id, plat_nomor)
);

create table if not exists public.pembayaran_bon (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id),
  no_kuitansi text, no_nota_referensi text, tanggal date, nama_agen text, bon_sebelumnya numeric default 0,
  bayar_cash numeric default 0, bayar_transfer numeric default 0, sisa_bon_akhir numeric default 0,
  keterangan text, created_at timestamptz default now()
);

-- Tarif lama yang masih dibaca bon_karyawan.html
create table if not exists public.harga (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id),
  nama_agen text, nama_barang text, satuan text, harga_jual numeric default 0, created_at timestamptz default now()
);

-- ===== Payroll =====
create table if not exists public.tarif_karyawan (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id),
  karyawan_id text not null references public.karyawan(id) on delete cascade, kategori text not null,
  tarif numeric default 0, unique (karyawan_id, kategori)
);

create table if not exists public.produksi_harian (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id),
  tanggal date, karyawan_id text not null references public.karyawan(id) on delete cascade, total_upah numeric default 0,
  q_goreng numeric default 0, l_goreng numeric default 0, q_kemas_pendek numeric default 0, l_kemas_pendek numeric default 0,
  q_kemas_panjang numeric default 0, l_kemas_panjang numeric default 0, q_pack_opp10 numeric default 0, l_pack_opp10 numeric default 0,
  q_pack_opp12 numeric default 0, l_pack_opp12 numeric default 0, q_pack_toples numeric default 0, l_pack_toples numeric default 0,
  q_pack_karakter numeric default 0, l_pack_karakter numeric default 0, q_repack_makaroni numeric default 0, l_repack_makaroni numeric default 0,
  q_press numeric default 0, l_press numeric default 0, created_at timestamptz default now()
);

create table if not exists public.karyawan_kasbon_tabungan (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id),
  karyawan_id text not null references public.karyawan(id) on delete cascade, jenis text, tanggal date,
  nominal numeric default 0, tenor int default 1, nominal_cicilan numeric default 0, keterangan text, created_at timestamptz default now()
);

create table if not exists public.riwayat_gajian (
  id bigint generated always as identity primary key, toko_id text not null references public.toko(id),
  karyawan_id text references public.karyawan(id) on delete set null, tanggal_mulai date, tanggal_selesai date,
  total_gaji numeric default 0, detail_produksi_json jsonb, created_at timestamptz default now()
);

-- Profil otomatis saat user mendaftar (role selalu 'karyawan'; admin dibuat oleh setup)
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, toko_id, nama_lengkap, role)
  values (new.id, new.raw_user_meta_data->>'toko_id', new.raw_user_meta_data->>'nama_lengkap', 'karyawan')
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

-- ===== RLS =====
do $$
declare t text;
begin
  foreach t in array array['agen','barang','harga_agen','pembelian_header','pembelian_detail','stok_keluar_bahan',
    'transaksi_pengiriman','transaksi_pengiriman_detail','karyawan','kendaraan','pesanan_pending','kas_manual',
    'rekap_laporan_driver','monitoring_kendaraan','pembayaran_bon','harga','tarif_karyawan','produksi_harian',
    'karyawan_kasbon_tabungan','riwayat_gajian'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists tenant_all on public.%I', t);
    execute format('create policy tenant_all on public.%I for all to authenticated using (toko_id = public.my_toko_id()) with check (toko_id = public.my_toko_id())', t);
  end loop;
end $$;

alter table public.toko enable row level security;
drop policy if exists toko_read on public.toko;
create policy toko_read on public.toko for select to anon, authenticated using (true);  -- dibutuhkan form daftar karyawan
drop policy if exists toko_update on public.toko;
create policy toko_update on public.toko for update to authenticated
  using (id = public.my_toko_id() and public.my_role() = 'admin') with check (id = public.my_toko_id());

alter table public.profiles enable row level security;
drop policy if exists profiles_read on public.profiles;
create policy profiles_read on public.profiles for select to authenticated using (id = auth.uid() or toko_id = public.my_toko_id());
drop policy if exists profiles_insert on public.profiles;
create policy profiles_insert on public.profiles for insert to authenticated with check (id = auth.uid() and role = 'karyawan');
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid() and role = public.my_role() and toko_id = public.my_toko_id());

alter table public.store_page_permissions enable row level security;
drop policy if exists perms_read on public.store_page_permissions;
create policy perms_read on public.store_page_permissions for select to authenticated using (store_id = public.my_toko_id());
drop policy if exists perms_admin on public.store_page_permissions;
create policy perms_admin on public.store_page_permissions for all to authenticated
  using (store_id = public.my_toko_id() and public.my_role() = 'superadmin') with check (store_id = public.my_toko_id());

-- ===== Storage logo toko =====
insert into storage.buckets (id, name, public) values ('logos', 'logos', true) on conflict (id) do nothing;
drop policy if exists logos_upload on storage.objects;
create policy logos_upload on storage.objects for insert to authenticated with check (bucket_id = 'logos');
drop policy if exists logos_read on storage.objects;
create policy logos_read on storage.objects for select to anon, authenticated using (bucket_id = 'logos');

insert into public.schema_migrations (version) values ('001') on conflict do nothing;
