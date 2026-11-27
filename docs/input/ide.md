# Ide Proyek: KosFinder

**KosFinder** adalah aplikasi mobile Android untuk membantu mahasiswa menemukan tempat kos di sekitar kampus secara cepat, terstruktur, dan mudah dibandingkan, sekaligus memudahkan pemilik kos dalam menawarkan serta mengelola informasi kamar kos.

---

## 1. Siapa Pengguna

- **Pencari Kos (Mahasiswa):** Terutama mahasiswa baru atau mahasiswa rantau yang sedang mencari tempat tinggal sementara di sekitar area kampus.
- **Pemilik Kos:** Pemilik atau pengelola tempat kos yang ingin mempublikasikan dan memperbarui informasi kamar kos yang tersedia kepada calon penyewa.

---

## 2. Masalah yang Ingin Diselesaikan

Pencari kos sering mengalami kesulitan untuk membandingkan harga sewa, fasilitas, jarak ke kampus, serta ketersediaan kamar secara cepat. Hal ini terjadi karena informasi kos masih tersebar di berbagai grup atau media sosial yang tidak terstruktur, sehingga pencari kos kerap harus melakukan survei langsung ke lokasi satu per satu yang memakan waktu dan tenaga.

---

## 3. Apa yang Diharapkan Bisa Dilakukan

Aplikasi versi pertama (v1) diharapkan dapat mendukung kemampuan berikut:

- **Melihat Daftar Kos:** Menampilkan daftar tempat kos lengkap dengan foto, harga sewa, fasilitas utama, serta lokasi atau jarak ke kampus.
- **Pencarian dan Filter Kos:** Mencari kos dan menyaring daftar kos berdasarkan kriteria tertentu, misalnya rentang harga atau fasilitas yang tersedia.
- **Detail Kos dan Kontak Pemilik:** Melihat informasi detail mengenai sebuah kos dan menghubungi pemilik kos secara langsung melalui informasi kontak yang tersedia.
- **Favorit dan Pengelolaan Data Kos:**
  - Menyimpan/menambahkan tempat kos ke dalam daftar favorit pribadi.
  - Menambah dan mengelola data kos (termasuk mengunggah foto kos serta menentukan titik lokasi GPS).

---

## 4. Batasan Proyek

- **Teknologi:** Aplikasi mobile dibangun menggunakan **Flutter** (target platform **Android**) dengan layanan backend, autentikasi, basis data, dan penyimpanan media menggunakan **Supabase**.
- **Waktu Pengerjaan:** Ruang lingkup dan target penyelesaian disesuaikan dengan jadwal perkuliahan **satu semester**.
- **Ruang Lingkup yang Tidak Dibuat di Versi Pertama (v1):**
  - Pembayaran sewa kos langsung di dalam aplikasi (*payment gateway*).
  - Fitur *chat real-time* di dalam aplikasi.
  - Sistem ulasan dan penilaian (*rating*) yang kompleks.
