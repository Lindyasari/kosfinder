# Product Requirements Document (PRD) — KosFinder (v1)

## 1. Masalah dan Tujuan yang Dapat Diukur

- **Masalah:** Pencari kos (terutama mahasiswa baru/rantau) kesulitan membandingkan harga sewa, fasilitas, jarak ke kampus, dan ketersediaan kamar secara cepat karena informasi tersebar di media sosial atau mengharuskan survei langsung satu per satu.
- **Tujuan Terukur (v1):**
  1. Pencari kos dapat mencari, memfilter, mengurutkan daftar kos, serta membuka kontak WhatsApp pemilik dari halaman detail dalam **≤ 3 ketukan** pada kondisi koneksi normal.
  2. **100%** listing kos yang tayang memuat atribut wajib terstruktur (nama, alamat, jarak ke kampus dalam meter, harga/bulan, jenis kos, status ketersediaan, 1–3 foto JPG/PNG ≤ 2 MB, nomor WhatsApp format `62...`).
  3. **100%** percobaan ubah/hapus data kos oleh selain pemilik asli ditolak di backend (**Supabase RLS**).
  4. Seluruh ruang lingkup v1 selesai dan diuji pada perangkat Android dalam jadwal **1 semester**.

---

## 2. Pengguna

| Peran | Deskripsi | Hak Akses Utama (v1) |
| --- | --- | --- |
| **Tamu (*Guest*)** | Pencari kos yang belum login | Melihat daftar & detail kos, mencari/filter/urutkan, membuka Google Maps & WhatsApp pemilik |
| **Pencari Kos (Mahasiswa)** | Pengguna terdaftar dengan peran tetap `Pencari Kos` | Seluruh akses *Guest* + menyimpan/menghapus daftar kos favorit pribadi |
| **Pemilik Kos** | Pengguna terdaftar dengan peran tetap `Pemilik Kos` | Menambah, mengubah, dan menghapus listing kos miliknya sendiri |

*Catatan:* Peran dipilih tetap saat registrasi menggunakan email dan password. Tidak ada peran Admin pada v1.

---

## 3. Scope Versi 1

### Masuk Scope (In-Scope v1)
- **Autentikasi & Otorisasi:** Registrasi/login **email dan password** via Supabase Auth dengan peran tetap; mode *guest* untuk jelajah; penegakan hak akses via Supabase RLS.
- **Daftar & Eksplorasi Kos:** Listing langsung tayang tanpa moderasi; pencarian kata kunci (nama kos/alamat); filter rentang harga, jenis kos (`Putra`/`Putri`/`Campur`), dan fasilitas dasar (`WiFi`, `AC`, `kamar mandi dalam`); pengurutan (`harga termurah`, `terbaru`). Jarak ke satu kampus acuan disimpan dalam **meter** dan ditampilkan dalam `m` (`< 1000 m`, misal `500 m`) atau `km` desimal (`≥ 1000 m`, misal `1.2 km`).
- **Detail Kos & Kontak:** Informasi lengkap, 1–3 foto, harga per bulan, status (`Tersedia`/`Penuh`), alamat teks, jarak ke kampus, koordinat GPS opsional, tombol `"Buka di Google Maps"` eksternal (berbasis koordinat GPS, atau pencarian teks alamat kos jika GPS kosong), serta tombol WhatsApp dengan pesan otomatis berisi nama kos ke nomor pemilik (`62...`).
- **Favorit (Login):** Tambah/hapus kos favorit; kos berstatus `Penuh` tetap tampil berlabel `"Penuh"`, sedangkan kos yang dihapus pemilik otomatis hilang dari Favorit.
- **Kelola Data Kos (Pemilik Kos):** Tambah, ubah, hapus listing milik sendiri; unggah/edit 1–3 foto (JPG/PNG, maks 2 MB/foto) ke Supabase Storage; input alamat manual, nomor WhatsApp per listing (format `62` tanpa `+`), serta koordinat GPS opsional via tombol `"Ambil Lokasi Saat Ini"` atau input manual.
- **Penanganan Kondisi Error & Kosong:** *Empty state* (pencarian/favorit kosong) dan pesan gagal koneksi internet.

### TIDAK Masuk Scope (Out-of-Scope v1)
- Pembayaran sewa langsung di dalam aplikasi (*payment gateway*).
- Fitur *chat real-time* di dalam aplikasi.
- Sistem ulasan dan penilaian (*rating*) kompleks.
- Login Google/OTP, peran Admin, dan alur moderasi listing.
- Peta interaktif di dalam aplikasi (*map view* / *map picker*).
- Periode sewa selain bulanan, hitungan jumlah kamar kosong detail, dan dukungan multi-kampus.

---

## 4. Non-Functional Requirements (NFR)

- **Keamanan:** Kebijakan Supabase RLS wajib menolak 100% operasi `INSERT`/`UPDATE`/`DELETE` listing atau foto oleh selain pemilik asli (diuji dengan akun pemilik berbeda dan akun `Pencari Kos`). Kunci konfigurasi disimpan di `.env` (diabaikan `.gitignore`).
- **Keandalan:** Saat koneksi terputus atau *timeout*, aplikasi tidak *crash*, menampilkan pesan error jaringan serta tombol coba lagi (diuji dalam mode pesawat). Penghapusan kos oleh pemilik menjaga konsistensi dengan menghapus relasi favorit terkait.
- **Kemudahan Pakai:** *Guest* dapat membuka daftar kos, menerapkan filter, dan menghubungi pemilik via WhatsApp tanpa hambatan login; hasil kosong selalu menampilkan panduan singkat (*empty state*).
- **Performa:** Daftar awal dan hasil pencarian/filter tampil dalam **≤ 3 detik** pada koneksi 4G/Wi-Fi standar; unggahan dibatasi **1–3 foto** per kos dengan ukuran maksimal **2 MB/foto** (JPG/PNG).
- **Privasi:** Daftar favorit hanya dapat diakses pemilik akun terkait (RLS per `user_id`); pengambilan lokasi GPS hanya dipicu saat pemilik menekan `"Ambil Lokasi Saat Ini"` (tanpa pelacakan latar belakang); nomor WhatsApp dan koordinat hanya berasal dari input listing pemilik.

---

## 5. User Stories & 6. Acceptance Criteria

### US01 — Registrasi dan Login dengan Peran Tetap
> **User Story:** Sebagai pengguna baru atau terdaftar, saya ingin mendaftar dan masuk menggunakan email dan password dengan peran tetap (`Pencari Kos` atau `Pemilik Kos`), agar saya dapat mengakses fitur sesuai peran secara aman.

- **US01-AC1:** *Given* pengguna di halaman registrasi, *When* mengisi email & password valid serta memilih peran `Pencari Kos` atau `Pemilik Kos` lalu mendaftar, *Then* akun tersimpan di Supabase Auth dengan peran tersebut dan sesi masuk aktif.
- **US01-AC2:** *Given* perangkat tidak memiliki koneksi internet, *When* pengguna menekan tombol masuk atau daftar, *Then* aplikasi tidak *crash* dan menampilkan pesan kegagalan koneksi beserta opsi coba lagi.

### US02 — Jelajah, Pencarian, Filter, dan Pengurutan Kos
> **User Story:** Sebagai Pencari Kos (termasuk *guest*), saya ingin melihat daftar kos serta mencari, memfilter, dan mengurutkannya, agar saya dapat membandingkan pilihan kos secara cepat.

- **US02-AC1:** *Given* pengguna *guest* di halaman daftar kos, *When* mencari kata kunci nama/alamat, memilih filter rentang harga, jenis kos, dan fasilitas dasar (`WiFi`, `AC`, `kamar mandi dalam`), serta memilih urutan termurah atau terbaru, *Then* daftar menampilkan kos yang sesuai dengan format jarak `m` (`< 1000 m`) atau `km` (`≥ 1000 m`).
- **US02-AC2:** *Given* tidak ada kos yang cocok dengan kata kunci/filter, *When* hasil dimuat, *Then* aplikasi menampilkan *empty state* yang menyatakan kos tidak ditemukan dan menyarankan ubah/reset filter.
- **US02-AC3:** *Given* koneksi internet gagal saat mengambil data kos, *When* daftar dibuka atau dimuat ulang, *Then* aplikasi menampilkan pesan error koneksi dan tombol coba lagi.

### US03 — Detail Kos, Lokasi Google Maps, dan Kontak WhatsApp
> **User Story:** Sebagai Pencari Kos (termasuk *guest*), saya ingin melihat detail kos lengkap dengan foto, jarak ke kampus, tombol Google Maps, dan tombol WhatsApp, agar saya dapat mengevaluasi kos dan menghubungi pemilik.

- **US03-AC1:** *Given* pengguna di halaman detail kos yang memiliki koordinat GPS dan nomor WhatsApp (`62...`), *When* menekan `"Buka di Google Maps"` atau tombol Hubungi Pemilik, *Then* Google Maps terbuka menuju koordinat tersebut atau WhatsApp terbuka ke nomor pemilik dengan pesan otomatis berisi nama kos.
- **US03-AC2:** *Given* kos tidak memiliki koordinat GPS (kosong), *When* pengguna menekan `"Buka di Google Maps"`, *Then* tombol tetap aktif dan membuka pencarian Google Maps menggunakan teks alamat kos.
- **US03-AC3:** *Given* koneksi internet gagal saat memuat detail atau WhatsApp gagal dibuka, *When* pengguna mengakses halaman/aksi tersebut, *Then* aplikasi menampilkan pesan error yang informatif tanpa mengalami *crash*.

### US04 — Pengelolaan Daftar Kos Favorit
> **User Story:** Sebagai Pencari Kos yang sudah login, saya ingin menyimpan dan menghapus kos ke daftar favorit serta melihat status terbarunya, agar saya dapat memantau kos pilihan dengan mudah.

- **US04-AC1:** *Given* `Pencari Kos` login telah memfavoritkan kos berstatus `Tersedia`, *When* pemilik mengubah status kos menjadi `Penuh`, *Then* kos tetap tampil di daftar Favorit dengan label `"Penuh"`; dan *When* pemilik menghapus kos tersebut, *Then* kos otomatis hilang dari daftar Favorit.
- **US04-AC2:** *Given* daftar Favorit kosong pada akun login (atau *guest* menekan tombol favorit), *When* halaman Favorit dibuka (atau tombol ditekan oleh *guest*), *Then* akun login melihat *empty state* favorit kosong, sedangkan *guest* diarahkan untuk login terlebih dahulu.

### US05 — Menambah Data Kos Baru
> **User Story:** Sebagai Pemilik Kos, saya ingin menambahkan data kos beserta 1–3 foto, harga bulanan, jenis, fasilitas, alamat, jarak dalam meter, nomor WhatsApp, dan koordinat GPS opsional, agar kos saya langsung tampil kepada calon penyewa.

- **US05-AC1:** *Given* `Pemilik Kos` login di form tambah kos, *When* mengisi seluruh field wajib (termasuk jarak dalam meter dan nomor WhatsApp diawali `62` tanpa `+`), mengunggah 1–3 foto JPG/PNG ≤ 2 MB, serta mengisi GPS via `"Ambil Lokasi Saat Ini"`/input manual atau mengosongkannya lalu simpan, *Then* data tersimpan di Supabase dan kos langsung tayang di daftar publik.
- **US05-AC2:** *Given* jumlah foto 0 atau >3, ukuran foto >2 MB, format bukan JPG/PNG, format nomor WhatsApp tidak diawali `62` tanpa `+`, atau akun `Pencari Kos` mengirim operasi tambah ke backend, *When* penyimpanan dijalankan, *Then* validasi form menolak input yang tidak sesuai dan Supabase RLS menolak akses tulis dari non-`Pemilik Kos`.

### US06 — Mengubah dan Menghapus Data Kos Milik Sendiri
> **User Story:** Sebagai Pemilik Kos, saya ingin mengubah informasi/foto/status ketersediaan atau menghapus listing kos milik saya sendiri, agar data tetap akurat dan aman dari perubahan pihak lain.

- **US06-AC1:** *Given* `Pemilik Kos` A membuka halaman kelola kos miliknya, *When* mengubah harga/status (`Tersedia`/`Penuh`), menambah/menghapus sebagian foto (tetap 1–3 foto JPG/PNG ≤ 2 MB), atau menghapus kos tersebut, *Then* perubahan tersimpan di Supabase dan langsung berlaku di daftar publik.
- **US06-AC2:** *Given* `Pemilik Kos` A (atau pengguna lain) mencoba mengubah atau menghapus kos milik `Pemilik Kos` B secara langsung melalui API backend, *When* permintaan diproses, *Then* Supabase RLS menolak permintaan tersebut dan data kos milik B tetap tidak berubah.
