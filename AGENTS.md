# AGENTS.md — Aturan Kerja Agen AI untuk Proyek KosFinder

## 1. Konteks Proyek & Dokumen Acuan

**KosFinder** adalah aplikasi mobile Android berbasis Flutter untuk membantu mahasiswa mencari tempat kos di sekitar kampus serta membantu pemilik kos mengelola listing kamar kos.

Sebelum mengerjakan task apa pun, jadikan dokumen berikut sebagai acuan utama:
- [docs/PRD.md](docs/PRD.md) — Kebutuhan produk, batasan v1, NFR, *user stories*, dan *acceptance criteria*.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — Arsitektur aplikasi, skema database, kebijakan RLS, dan struktur folder.
- [docs/TASKS.md](docs/TASKS.md) — Daftar task terurut dan cakupan masing-masing task.

---

## 2. Cara Kerja

- **Satu task per permintaan:** Fokus menyelesaikan tepat satu task sesuai instruksi pengguna.
- **Batas perubahan file:** Jangan mengubah, menghapus, atau merapikan file di luar cakupan task yang diminta.
- **Rencanakan perubahan besar:** Untuk perubahan arsitektural atau yang menyentuh banyak file, buat dan sepakati rencana terlebih dahulu sebelum implementasi.
- **Solusi paling sederhana:** Pilih pendekatan paling langsung dan mudah dirawat; hindari *over-engineering* atau penambahan fitur di luar PRD v1.
- **Manajemen dependensi:** Jangan menambahkan package baru ke `pubspec.yaml` tanpa persetujuan eksplisit dari pengguna.

---

## 3. Stack Teknologi

- **Framework:** Flutter (target platform Android)
- **State Management:** `Provider`
- **Backend & Penyimpanan:** Supabase (Auth email & password, PostgreSQL + RLS, dan Supabase Storage)

---

## 4. Aturan Keamanan

- **Tanpa kredensial di kode:** Jangan pernah menulis API key, URL rahasia, token, atau password secara langsung di kode sumber atau dokumen yang di-commit. Gunakan file `.env` yang diabaikan oleh `.gitignore`.
- **Dilarang memakai `service_role` key di aplikasi:** Aplikasi Flutter hanya boleh memakai `anon`/publishable key Supabase; `service_role` key tidak boleh berada di sisi klien.
- **Otorisasi di backend:** Semua aturan hak akses (misalnya hanya pemilik asli yang dapat mengubah/menghapus kos miliknya, dan hanya pemilik akun yang dapat membaca/mengubah daftar favoritnya) wajib ditegakkan melalui **Row Level Security (RLS)** di Supabase, bukan hanya di sisi UI.

---

## 5. Aturan Git

- **Satu task satu commit:** Setiap task yang selesai dikerjakan disimpan dalam satu commit terpisah.
- **Format pesan commit:** Pesan commit wajib menyebut ID task (contoh: `feat(T01): ...` atau `fix(T03): ...`).

---

## 6. Definition of Done (DoD)

Suatu task implementasi dianggap selesai apabila memenuhi seluruh kriteria berikut:
1. `flutter analyze` bersih (tidak ada error atau peringatan yang tertinggal).
2. `flutter test` lulus seluruhnya.
3. Aplikasi berhasil dijalankan dan diverifikasi pada perangkat uji (device Android).
4. Laporan akhir secara jujur menyebutkan apa saja yang telah diuji dan apa saja yang belum diuji.

---

## 7. Identitas Pengembang (Halaman About)

Pada halaman **About** di dalam aplikasi, wajib menampilkan NIM dan Nama pengembang berikut:
- **2415051017 - Ni Komang Tri Lindyasari**
