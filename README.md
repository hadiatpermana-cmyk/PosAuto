# Storedigital POS - paket penjualan

## Deploy (penjual)
1. Upload folder ini ke GitHub, import ke Vercel (tanpa build command).
2. Selesai. Jangan isi apa pun di Environment Variables.

## Setup (pembeli)
1. Buat project kosong di supabase.com.
2. Authentication -> Sign In / Providers -> Email: matikan "Confirm email".
3. Buka aplikasi -> otomatis ke setup.html -> isi data -> "Buat Database".
4. Bagikan link karyawan yang muncul setelah setup (atau isi SUPABASE_URL & SUPABASE_ANON_KEY di Vercel agar otomatis).

Gunakan connection string "Session pooler" (bukan Direct connection).

## Update versi
Tambahkan file migrasi baru (mis. 002_*.sql) dan catat di tabel schema_migrations.
