# Arsitektur Aplikasi — KosFinder (v1)

Dokumen ini menjelaskan rancangan paling sederhana yang memenuhi [PRD.md](PRD.md) dan aturan kerja di [AGENTS.md](../AGENTS.md).

---

## 1. Komponen Aplikasi (`Screen - Provider - Repository - Supabase`)

Aliran data berjalan satu arah: **`Screen` → `Provider` → `Repository` → `Supabase`**. UI tidak memanggil klien Supabase secara langsung.

| Lapisan | Komponen & Tugas | Story Terkait |
| --- | --- | --- |
| **Core / Config** | `lib/core/supabase_config.dart`: Membaca `SUPABASE_URL` dan `SUPABASE_ANON_KEY` dari `--dart-define` serta inisialisasi Supabase. | `US01`–`US06` |
| **Model** | `UserProfile`, `Kos`: Representasi data profil/peran dan listing kos (harga bertipe `int`, jarak `int` meter, daftar URL foto, GPS opsional). | `US01`–`US06` |
| **Repository** | `AuthRepository`: Registrasi email/password + metadata peran, login, logout, dan baca `profiles`. | `US01`, `US04`–`US06` |
| | `KosRepository`: Query daftar kos (cari, filter, urutkan), detail kos, CRUD listing milik sendiri, serta unggah/hapus foto ke bucket `kos-photos`. | `US02`, `US03`, `US05`, `US06` |
| | `FavoriteRepository`: Ambil daftar favorit user, tambah favorit, hapus favorit. | `US04` |
| **Provider** | `AuthProvider`: Menyimpan sesi aktif, peran tetap (`pencari_kos`/`pemilik_kos`), status loading & error koneksi. | `US01`, `US04`–`US06` |
| | `KosListProvider`: Menyimpan daftar kos publik, kata kunci, filter (harga, jenis, fasilitas), urutan (`termurah`/`terbaru`), *empty* & *error state*. | `US02` |
| | `KosDetailProvider`: Memuat detail kos terpilih dan menangani aksi peluncuran Google Maps / WhatsApp. | `US03`, `US04` |
| | `FavoriteProvider`: Mengelola daftar favorit pengguna login beserta status terbaru (`Tersedia`/`Penuh`). | `US04` |
| | `OwnerKosProvider`: Mengelola daftar kos milik pemilik, validasi form (1–3 foto JPG/PNG ≤ 2 MB, WA `62...`), serta pengambilan GPS opsional. | `US05`, `US06` |
| **Screen** | `HomeKosListScreen`, `KosDetailScreen`, `LoginScreen`, `RegisterScreen`, `FavoritesScreen`, `OwnerKosListScreen`, `KosFormScreen`, `AboutScreen`. | `US01`–`US06` + `AGENTS.md` |

**Struktur Folder `lib/`:** `core/` (konfigurasi & helper format jarak/harga), `models/`, `repositories/`, `providers/`, `screens/`, `widgets/`.

---

## 2. Daftar Layar dan Alur Navigasi

1. **`HomeKosListScreen`** (`US02`): Halaman awal (*guest* langsung bisa menjelajah). Menyediakan pencarian, filter, urutkan, kartu kos, dan menu navigasi (Login/Logout, Favorit, Kelola Kos, About).
2. **`KosDetailScreen`** (`US03`, `US04`): Menampilkan 1–3 foto, detail kos, tombol Favorit, tombol `"Buka di Google Maps"` (koordinat GPS atau fallback teks alamat), dan tombol WhatsApp dengan pesan otomatis nama kos.
3. **`LoginScreen` & `RegisterScreen`** (`US01`): Masuk dan daftar email/password dengan pilihan peran tetap (`Pencari Kos` / `Pemilik Kos`).
4. **`FavoritesScreen`** (`US04`): Daftar kos favorit pengguna login (menampilkan label `"Penuh"` jika status penuh; *empty state* jika kosong).
5. **`OwnerKosListScreen` & `KosFormScreen`** (`US05`, `US06`): Khusus `Pemilik Kos` untuk melihat, menambah, mengubah (info/status/foto), dan menghapus kos miliknya; dilengkapi tombol `"Ambil Lokasi Saat Ini"` + input koordinat manual.
6. **`AboutScreen`** (`AGENTS.md`): Menampilkan info aplikasi dan identitas pengembang (`2415051017 - Ni Komang Tri Lindyasari`).

**Alur Navigasi:**
`HomeKosListScreen` → tap kartu → `KosDetailScreen` → (Maps / WhatsApp eksternal). Dari Beranda/Detail: tap Favorit saat *guest* → `LoginScreen` ↔ `RegisterScreen`; saat login `Pencari Kos` → `FavoritesScreen`; saat login `Pemilik Kos` → `OwnerKosListScreen` → `KosFormScreen`; menu About → `AboutScreen`.

---

## 3. Rencana Database & Aturan Akses (Supabase + RLS)

Skema lengkap didefinisikan pada [001_init.sql](../supabase/migrations/001_init.sql):

- **`public.profiles`** (1:1 ke `auth.users`):
  - Kolom: `id (uuid PK, FK auth.users ON DELETE CASCADE)`, `role (text NOT NULL: 'pencari_kos' | 'pemilik_kos')`, `created_at (timestamptz)`.
  - Diisi otomatis oleh trigger `on_auth_user_created` dari metadata registrasi agar peran bersifat tetap.
  - RLS: `SELECT` hanya pemilik akun (`auth.uid() = id`); klien tidak boleh `UPDATE`/`DELETE`.
- **`public.kos`** (N:1 ke `profiles`):
  - Kolom: `id (uuid PK)`, `owner_id (uuid FK profiles ON DELETE CASCADE)`, `name (text)`, `address (text)`, `distance_meters (integer >= 0)`, `monthly_price (integer > 0)`, `kos_type (text: 'Putra'|'Putri'|'Campur')`, `facilities (text[])`, `availability_status (text: 'Tersedia'|'Penuh')`, `whatsapp_number (text, regex ^62[0-9]{8,15}$)`, `latitude (double precision, nullable)`, `longitude (double precision, nullable)`, `photo_urls (text[], panjang 1..3)`, `created_at`, `updated_at`.
  - RLS: `SELECT` publik (`anon` & `authenticated`); `INSERT` hanya `pemilik_kos` dengan `auth.uid() = owner_id`; `UPDATE` & `DELETE` hanya pemilik asli (`auth.uid() = owner_id` dan peran `pemilik_kos`).
- **`public.favorites`** (N:1 ke `profiles` dan `kos`):
  - Kolom: `id (uuid PK)`, `user_id (uuid FK profiles ON DELETE CASCADE)`, `kos_id (uuid FK kos ON DELETE CASCADE)`, `created_at`, `UNIQUE(user_id, kos_id)`.
  - Relasi `ON DELETE CASCADE` memastikan kos yang dihapus pemilik otomatis hilang dari Favorit (`US04-AC1`).
  - RLS: `SELECT`, `INSERT` (peran `pencari_kos`), dan `DELETE` hanya oleh pemilik akun (`auth.uid() = user_id`).
- **Storage Bucket `kos-photos`** (publik baca):
  - File disimpan dengan path `<owner_id>/<nama_file>`. `SELECT` publik; `INSERT`/`UPDATE`/`DELETE` hanya `pemilik_kos` terautentikasi pada folder `auth.uid()` miliknya.

---

## 4. Konfigurasi Lingkungan (`--dart-define`)

URL proyek dan *anon key* Supabase **tidak ditulis** di kode sumber maupun di-commit ke Git. Kode membacanya saat kompilasi menggunakan `String.fromEnvironment`:

```dart
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
```

Saat menjalankan atau mem-build aplikasi secara lokal, nilai disuntikkan melalui `--dart-define` atau `--dart-define-from-file=.env` (file `.env` diabaikan oleh `.gitignore`). `service_role` key dilarang keras berada di aplikasi Flutter.

---

## 5. Cara Rilis (Build APK & GitHub Release)

1. Pastikan `flutter analyze` bersih dan `flutter test` lulus.
2. Build APK rilis Android dengan variabel konfigurasi:
   ```bash
   flutter build apk --release --dart-define-from-file=.env
   ```
3. Uji `build/app/outputs/flutter-apk/app-release.apk` pada perangkat Android (`RMX3630`).
4. Buat tag versi Git (misalnya `v1.0.0`), push tag ke GitHub, lalu buat **GitHub Release** dan unggah `app-release.apk` beserta catatan rilis fitur v1.

---

## 6. Package yang Dibutuhkan

| Package | Alasan Penggunaan | Story Terkait |
| --- | --- | --- |
| `provider` | State management sederhana & terstruktur sesuai `AGENTS.md`. | `US01`–`US06` |
| `supabase_flutter` | Autentikasi email/password, query database + RLS, dan upload Storage foto. | `US01`–`US06` |
| `image_picker` | Memilih 1–3 foto kos (JPG/PNG) dari galeri/kamera perangkat. | `US05`, `US06` |
| `geolocator` | Mengambil koordinat GPS perangkat secara opsional saat pemilik mengisi lokasi. | `US05`, `US06` |
| `url_launcher` | Membuka Google Maps eksternal (koordinat/alamat) dan WhatsApp dengan pesan otomatis. | `US03` |
| `intl` | Memformat `monthly_price` (angka) menjadi format mata uang Rupiah yang rapi. | `US02`–`US05` |
