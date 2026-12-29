# Arsip Surat Keluar Puskesmas (Flutter Web + Supabase)

## 1. Siapkan Supabase
1. Buat project di https://supabase.com (region: Singapore).
2. Buka **SQL Editor**, tempel seluruh isi `supabase/schema.sql`, klik Run.
3. Buka **Authentication > Users > Add user**, buat akun (email + password, centang Auto Confirm).
4. Semua akun yang dibuat punya akses yang sama (tambah, edit, unduh Excel, kelola data referensi).
5. Salin **Project URL** dan **anon public key** dari Project Settings > API.

## 2. Siapkan proyek Flutter
```
cd arsip_surat
flutter create . --platforms web
```
Buka `lib/config.dart`, isi `supabaseUrl`, `supabaseAnonKey`, dan `namaPuskesmas`.

```
flutter pub get
flutter run -d chrome
```

## 3. Rilis
```
flutter build web --release
```
Unggah isi folder `build/web` ke Firebase Hosting, Netlify, atau Cloudflare Pages.

## Aturan penting
- Nomor urut dibuat oleh database (trigger), per tahun dari **tanggal surat**, mulai dari 1 tiap tahun.
- Surat tidak bisa dihapus (tidak ada policy DELETE). Tahun pada tanggal surat tidak bisa diubah saat edit.
- Kalau tahun tanggal salah input, hubungi admin untuk dikoreksi lewat SQL Editor.
