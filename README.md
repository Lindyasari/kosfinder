# KosFinder (`v0.1.0`)

**KosFinder** adalah aplikasi mobile Android berbasis **Flutter** dan **Supabase** untuk membantu mahasiswa mencari serta membandingkan tempat kos di sekitar kampus secara cepat, sekaligus membantu pemilik kos mengelola listing kamar kos.

Dikembangkan oleh: **2415051017 - Ni Komang Tri Lindyasari**

---

## Fitur Utama (`v0.1.0` — Slice 1 s.d. Slice 5)

- **Jelajah & Detail Kos (*Guest* & Login):**
  - Melihat daftar kos lengkap dengan foto, tipe kos (`Putra` / `Putri` / `Campur`), status ketersediaan (`Tersedia` / `Penuh`), harga bulanan (`Rp`), alamat, fasilitas, serta jarak ke kampus (`m` untuk `< 1000 m` dan `km` untuk `≥ 1000 m`).
  - Membuka detail kos dengan galeri 1–3 foto, tombol **"Buka di Google Maps"** (memakai koordinat GPS atau *fallback* teks alamat), dan tombol **"Hubungi Pemilik via WhatsApp"** dengan pesan otomatis berisi nama kos.
- **Pencarian, Filter, dan Pengurutan:**
  - Pencarian kata kunci pada nama kos atau alamat (*case-insensitive*).
  - Filter berdasarkan tipe kos, rentang harga bulanan, dan fasilitas dasar (`WiFi`, `AC`, `Kamar Mandi Dalam`), serta pengurutan (`Terbaru` / `Harga Termurah`) dan *empty state* `"Kos Tidak Ditemukan"`.
- **Autentikasi & *Role Guard* Pemilik:**
  - Registrasi dan login email & password melalui Supabase Auth dengan peran tetap (`Pencari Kos` atau `Pemilik Kos`) yang disimpan pada `public.profiles`.
  - Area `Kelola Kos` dilindungi *role guard* di sisi aplikasi dan **Row Level Security (RLS)** di Supabase.
- **Kelola Kos Pemilik & Ketersediaan Kamar:**
  - Tambah, ubah, dan hapus listing kos milik sendiri (`owner_id`), lengkap dengan unggah 1–3 foto (`JPG`/`PNG`, maks `2 MB`/foto) ke bucket `kos-photos`, validasi nomor WhatsApp (`62...`), serta titik lokasi GPS opsional (`"Ambil Lokasi Saat Ini"` atau input manual).
  - Aksi ubah cepat status ketersediaan `Tersedia` ↔ `Penuh` yang langsung tersinkron ke beranda dan detail kos.
- **Halaman Tentang Aplikasi (`AboutScreen`):** Menampilkan informasi aplikasi dan identitas pengembang.

---

## Cara Menjalankan Proyek

### 1. Prasyarat
- Flutter SDK (target Android) & perangkat/emulator Android.
- Proyek Supabase yang sudah menjalankan migrasi skema & RLS pada [supabase/migrations/001_init.sql](supabase/migrations/001_init.sql).

### 2. Konfigurasi Lingkungan (`.env`)
Jangan menuliskan URL proyek atau kunci Supabase asli ke dalam kode sumber atau commit Git. Buat file `.env` di root proyek (sudah diabaikan oleh `.gitignore`) dengan nilai placeholder berikut, lalu ganti dengan kredensial proyek Supabase Anda sendiri:

```env
SUPABASE_URL=https://contoh-proyek-anda.supabase.co
SUPABASE_ANON_KEY=contoh-publishable-atau-anon-key-anda
```

*(Catatan: `service_role` key tidak pernah digunakan di aplikasi Flutter.)*

### 3. Menjalankan Aplikasi & Pengujian

```bash
# 1. Pasang dependensi
flutter pub get

# 2. Jalankan analisis statis & seluruh unit/widget test
flutter analyze
flutter test

# 3. Jalankan di perangkat Android menggunakan .env lokal
flutter run --dart-define-from-file=.env

# Atau jalankan langsung dengan --dart-define tanpa file .env
flutter run \
  --dart-define=SUPABASE_URL=https://contoh-proyek-anda.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=contoh-publishable-atau-anon-key-anda

# 4. Build APK rilis Android
flutter build apk --release --dart-define-from-file=.env
```

---

## Batasan Versi 1 (`v0.1.0`)

- **Fitur Favorit (`US04`) ditunda:** Skema database dan policy RLS untuk `public.favorites` sudah disiapkan di [001_init.sql](supabase/migrations/001_init.sql), namun antarmuka dan alur simpan/daftar favorit (`US04-AC1`, `US04-AC2`) belum diimplementasikan pada rilis `v0.1.0` karena berada di luar cakupan Slice 1–5 pada [docs/TASKS.md](docs/TASKS.md).
- **Fitur di luar cakupan v1:** Pembayaran sewa di dalam aplikasi (*payment gateway*), *chat real-time*, sistem ulasan/rating kompleks, peran Admin/moderasi listing, peta interaktif di dalam aplikasi, login Google/OTP, periode sewa selain bulanan, dan multi-kampus.
- **Signing rilis:** Konfigurasi `buildTypes.release` pada `android/app/build.gradle.kts` masih memakai kunci signing debug bawaan Flutter untuk keperluan uji internal.

---

## Dokumen Terkait

- [PRD (`docs/PRD.md`)](docs/PRD.md)
- [Arsitektur (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Daftar Task (`docs/TASKS.md`)](docs/TASKS.md)
- [Rencana & Hasil Uji (`docs/test-plan.md`)](docs/test-plan.md)
- [Aturan Kerja Agen (`AGENTS.md`)](AGENTS.md)
