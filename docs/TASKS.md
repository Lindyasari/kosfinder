# Daftar Task Implementasi — KosFinder (v1)

Dokumen ini disusun berdasarkan [AGENTS.md](../AGENTS.md), [PRD.md](PRD.md), dan [ARCHITECTURE.md](ARCHITECTURE.md) dengan pendekatan *vertical slice* sehingga aplikasi dapat dijalankan dan diuji pada setiap *slice*.

---

## Slice 1 — Daftar dan Detail Kos (Wajib)

| ID | Tujuan Singkat | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| T01 | Setup package inti (`provider`, `supabase_flutter`, `intl`, `url_launcher`), konfigurasi `--dart-define`, dan inisialisasi aplikasi | `US01-AC2`, `US02-AC3`, `AGENTS.md` | `pubspec.yaml`, `lib/core/supabase_config.dart`, `lib/main.dart`, `lib/app.dart`, `test/core/supabase_config_test.dart` | Jalankan `flutter analyze`, `flutter test`, dan `flutter run --dart-define-from-file=.env` di `RMX3630` | Belum dikerjakan |
| T02 | Buat model `Kos` (`monthly_price` bertipe `int`, `distance_meters` `int`, `photo_urls`, GPS opsional) serta formatter harga & jarak (`m`/`km`) | `US02-AC1`, `US03-AC1` | `lib/models/kos.dart`, `lib/core/formatters.dart`, `test/models/kos_test.dart` | Jalankan `flutter test` untuk parsing JSON Supabase dan format harga/jarak (`< 1000 m` vs `>= 1000 m`) | Belum dikerjakan |
| T03 | Buat `KosRepository` dan `KosListProvider` untuk membaca daftar kos awal dari Supabase serta menangani status loading, kosong, dan gagal koneksi | `US02-AC1`, `US02-AC2`, `US02-AC3` | `lib/repositories/kos_repository.dart`, `lib/providers/kos_list_provider.dart`, `test/providers/kos_list_provider_test.dart` | Jalankan `flutter analyze` dan `flutter test` untuk skenario sukses, data kosong, dan error jaringan | Belum dikerjakan |
| T04 | Buat `HomeKosListScreen` (kartu kos, *empty state*, *error state* + coba lagi) dan `AboutScreen` (`2415051017 - Ni Komang Tri Lindyasari`) | `US02-AC1`, `US02-AC2`, `US02-AC3`, `AGENTS.md` | `lib/screens/home_kos_list_screen.dart`, `lib/screens/about_screen.dart`, `lib/widgets/kos_card.dart`, `lib/app.dart` | Jalankan di `RMX3630`: cek data awal database tampil, mode pesawat tampil tombol coba lagi, dan About tampil NIM + Nama | Belum dikerjakan |
| T05 | Buat `KosDetailProvider` dan `KosDetailScreen` (galeri 1–3 foto, detail kos, tombol Google Maps dengan fallback alamat, dan tombol WhatsApp pesan otomatis) | `US03-AC1`, `US03-AC2`, `US03-AC3` | `lib/providers/kos_detail_provider.dart`, `lib/screens/kos_detail_screen.dart`, `lib/core/external_launcher.dart`, `test/core/external_launcher_test.dart` | Jalankan `flutter test` builder URL Maps/WA serta uji tap kartu ke detail, Maps, dan WhatsApp di `RMX3630` | Belum dikerjakan |

## Slice 2 — Pencarian dan Filter (Wajib)

| ID | Tujuan Singkat | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| T06 | Tambahkan pencarian kata kunci (nama/alamat), filter (`Putra`/`Putri`/`Campur`, rentang harga, fasilitas dasar), dan pengurutan (`termurah`/`terbaru`) di repository & provider | `US02-AC1`, `US02-AC2` | `lib/repositories/kos_repository.dart`, `lib/providers/kos_list_provider.dart`, `test/providers/kos_list_filter_test.dart` | Jalankan `flutter analyze` dan `flutter test` untuk query kata kunci, filter, sorting, dan reset filter | Belum dikerjakan |
| T07 | Tambahkan UI pencarian, filter, urutkan, serta *empty state* hasil tidak ditemukan + tombol reset di `HomeKosListScreen` | `US02-AC1`, `US02-AC2` | `lib/screens/home_kos_list_screen.dart`, `lib/widgets/kos_filter_sheet.dart` | Jalankan `flutter analyze`, `flutter test`, dan uji pencarian/filter/sort/hasil kosong di `RMX3630` | Belum dikerjakan |

## Slice 3 — Login Pemilik (Wajib)

| ID | Tujuan Singkat | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| T08 | Buat model `UserProfile`, `AuthRepository`, dan `AuthProvider` untuk autentikasi email/password Supabase Auth dan baca `role` dari `public.profiles` | `US01-AC1`, `US01-AC2` | `lib/models/user_profile.dart`, `lib/repositories/auth_repository.dart`, `lib/providers/auth_provider.dart`, `test/providers/auth_provider_test.dart` | Jalankan `flutter analyze` dan `flutter test` untuk state login, register, baca role, logout, dan error koneksi | Belum dikerjakan |
| T09 | Buat `LoginScreen` dan `RegisterScreen` (pilih peran tetap `pencari_kos` / `pemilik_kos`) serta tombol masuk/keluar di `HomeKosListScreen` | `US01-AC1`, `US01-AC2` | `lib/screens/login_screen.dart`, `lib/screens/register_screen.dart`, `lib/screens/home_kos_list_screen.dart`, `lib/app.dart` | Jalankan di `RMX3630`: uji registrasi & login email/password serta uji mode pesawat (`US01-AC2`) | Belum dikerjakan |
| T10 | Tambahkan *role guard* area pemilik (`role == 'pemilik_kos'`) dan `OwnerKosListScreen` yang menampilkan daftar kos milik `owner_id` yang login | `US01-AC1`, `US06-AC1`, `US06-AC2` | `lib/providers/owner_kos_provider.dart`, `lib/screens/owner_kos_list_screen.dart`, `lib/screens/home_kos_list_screen.dart`, `lib/app.dart` | Jalankan di `RMX3630`: verifikasi `pemilik_kos` bisa masuk area pemilik sedangkan *guest* dan `pencari_kos` ditolak | Belum dikerjakan |

## Slice 4 — Tambah, Ubah, Hapus Kos Milik Sendiri (Wajib)

| ID | Tujuan Singkat | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| T11 | Tambahkan `image_picker` dan `geolocator`, izin Android, serta helper validasi nomor WA (`62...`), foto (1–3 JPG/PNG ≤ 2 MB), dan GPS opsional | `US05-AC1`, `US05-AC2` | `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`, `lib/core/kos_validators.dart`, `lib/core/location_helper.dart`, `test/core/kos_validators_test.dart` | Jalankan `flutter analyze`, `flutter test` validator WA/foto, dan cek dialog izin galeri/lokasi di `RMX3630` | Belum dikerjakan |
| T12 | Tambahkan upload/hapus foto ke bucket `kos-photos` (`<owner_id>/<file>`) serta operasi tambah, ubah, dan hapus kos milik sendiri pada `KosRepository` & `OwnerKosProvider` | `US05-AC1`, `US05-AC2`, `US06-AC1`, `US06-AC2` | `lib/repositories/kos_repository.dart`, `lib/providers/owner_kos_provider.dart`, `test/providers/owner_kos_provider_test.dart` | Jalankan `flutter analyze` dan `flutter test` untuk validasi 1–3 foto dan state CRUD pemilik | Belum dikerjakan |
| T13 | Buat `KosFormScreen` (tambah & edit kos milik sendiri) dan konfirmasi hapus kos di `OwnerKosListScreen` dengan penegakan RLS milik `owner_id` | `US05-AC1`, `US05-AC2`, `US06-AC1`, `US06-AC2` | `lib/screens/kos_form_screen.dart`, `lib/screens/owner_kos_list_screen.dart`, `lib/app.dart` | Jalankan di `RMX3630`: uji tambah (1–3 foto, WA `62...`, GPS opsional), edit, hapus kos sendiri, serta uji penolakan RLS oleh pemilik lain | Belum dikerjakan |

## Slice 5 — Ketersediaan Kamar (Bonus)

| ID | Tujuan Singkat | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| T14 | Tambahkan aksi ubah cepat status ketersediaan (`Tersedia`/`Penuh`) pada kos milik sendiri dan perbarui tampilan badge status di daftar & detail kos | `US06-AC1`, `US02-AC1`, `US03-AC1` | `lib/repositories/kos_repository.dart`, `lib/providers/owner_kos_provider.dart`, `lib/screens/owner_kos_list_screen.dart`, `lib/widgets/kos_card.dart`, `lib/screens/kos_detail_screen.dart` | Jalankan `flutter analyze`, `flutter test`, dan verifikasi perubahan status `Tersedia` ↔ `Penuh` di `RMX3630` | Belum dikerjakan |

---

## Catatan & Checklist Pemeriksaan

- [x] **Prioritas Slice:** **Slice 1 sampai Slice 4 wajib** diselesaikan sebagai cakupan utama; **Slice 5 bersifat bonus** (fitur Favorit `US04` pada PRD dapat ditambahkan setelah Slice 1–5 apabila waktu mencukupi).
- [x] **Ukuran Task:** Setiap task (`T01`–`T14`) kecil, fokus pada 1 perubahan terukur, dan dapat diuji dalam satu siklus (1 task = 1 commit sesuai `AGENTS.md`).
- [x] **Urutan Eksekusi:** Urutan task memungkinkan aplikasi langsung dapat dijalankan dan diuji di perangkat Android (`RMX3630`) sejak akhir **Slice 1** (`T04`–`T05`), lalu bertambah secara inkremental pada setiap slice berikutnya.
- [x] **Persetujuan Package:** Penambahan package pada `pubspec.yaml` (`T01` dan `T11`) tetap meminta persetujuan eksplisit pengguna sebelum dikerjakan sesuai `AGENTS.md`.
