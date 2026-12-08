# ShareSpace Mobile ♻️

**Proyek Akhir Semester Pemrograman Berbasis Platform — Kelompok B05**

**Tema:** Sustainable Living — Waste Management & Conscious Shopping

## Deskripsi Aplikasi

ShareSpace Mobile adalah versi Flutter dari ShareSpace Web, platform peminjaman barang berbasis komunitas untuk mahasiswa dan warga sekitar. Pengguna bisa meminjam barang yang hanya sesekali dibutuhkan, seperti kalkulator, raket, atau buku referensi, tanpa harus membeli baru. Tujuannya adalah menghemat biaya dan mengurangi limbah dengan memanfaatkan barang yang sudah ada.

## Anggota Kelompok

| Nama                     | NPM        |
| ------------------------ | ---------- |
| Muhammad Taufiq Ramadhan | 2506536143 |
| Azka Nur Jauhar          | 2506612410 |
| Fadhil Abdurrohman       | 2506656690 |
| Maximus Quinn Hertada    | 2506613552 |
| Matthew Raeann Alexandra | 2506544763 |

## Daftar Modul dan Pembagian Kerja

Pembagian modul mengikuti Proyek Tengah Semester. Tabel ini menjelaskan cakupan modul yang akan dibawa ke aplikasi mobile.

| No. | Modul                           | Penanggung Jawab         | Cakupan                                                                                      |
| --- | ------------------------------- | ------------------------ | -------------------------------------------------------------------------------------------- |
| 1   | Autentikasi & Manajemen Akun    | Azka Nur Jauhar          | Registrasi, masuk, keluar, dan pengelolaan profil pengguna.                                  |
| 2   | Katalog & Manajemen Barang      | Matthew Raeann Alexandra | Menelusuri katalog, melihat detail, dan mengelola barang yang dipinjamkan.                   |
| 3   | Transaksi Peminjaman            | Fadhil Abdurrohman       | Mengajukan dan menanggapi permintaan serta memantau status peminjaman hingga pengembalian.   |
| 4   | Lokasi COD & Jadwal Pengambilan | Muhammad Taufiq Ramadhan | Menentukan titik temu serta menjadwalkan pengambilan dan pengembalian barang.                |
| 5   | Review, Reputasi & Laporan      | Maximus Quinn Hertada    | Memberi ulasan setelah transaksi selesai, melihat reputasi pengguna, dan melaporkan masalah. |

## Peran Pengguna

- **Peminjam:** mencari barang, mengajukan peminjaman, dan mengikuti perkembangan transaksi.
- **Pemilik barang:** menawarkan dan mengelola barang serta menanggapi permintaan peminjaman.
- **Admin:** mengawasi aktivitas platform dan meninjau laporan pengguna.

Satu akun dapat berperan sebagai peminjam dan pemilik barang, tergantung transaksinya.

## Alur Integrasi Mobile dan Web

Aplikasi Flutter dirancang untuk memakai backend Django dari ShareSpace Web di PWS. Keduanya menggunakan basis data ShareSpace yang sama di server Django. Flutter tidak mengakses basis data secara langsung.

1. Flutter mengirim permintaan HTTPS ke endpoint modul di **Django REST Framework (DRF)** pada ShareSpace Web.
2. Backend memeriksa hak akses, memvalidasi data masukan, lalu membaca atau memperbarui data melalui model Django.
3. Backend mengirim respons JSON. Flutter mengolah respons untuk menampilkan data, memperbarui tampilan setelah perubahan, atau menampilkan pesan kesalahan.

### Daftar Endpoint DRF

#### Modul 2 — Katalog & Manajemen Barang (`/api/v1/items/`)

| Method                         | Endpoint                         | Akses                                      | Deskripsi                                   |
| ------------------------------ | -------------------------------- | ------------------------------------------ | ------------------------------------------- |
| `GET`, `HEAD`              | `/api/v1/items/`               | Publik                                     | Daftar barang yang tampil di katalog.       |
| `POST`                       | `/api/v1/items/`               | Pengguna login                             | Menambahkan barang milik akun tersebut.     |
| `GET`, `HEAD`              | `/api/v1/items/mine/`          | Pengguna login                             | Daftar barang milik akun yang sedang login. |
| `GET`, `HEAD`              | `/api/v1/items/<int:item_id>/` | Publik untuk barang yang tampil di katalog | Detail barang.                              |
| `PUT`, `PATCH`, `DELETE` | `/api/v1/items/<int:item_id>/` | Pemilik barang atau staff                  | Memperbarui atau menghapus barang.          |

#### Modul 4 — Lokasi COD & Jadwal Pengambilan (`/api/cod/`)

Endpoint berikut tersedia di backend Django ShareSpace.

**Base URL:**

```text
/api/cod/
```

Path di atas digabung dengan base URL PWS, atau `http://10.0.2.2:8000` jika aplikasi dijalankan di emulator Android.

**Daftar Endpoint:**

| Method    | Endpoint                             | Deskripsi                                                   | Catatan                                                                                  |
| --------- | ------------------------------------ | ----------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| GET       | `/locations/`                      | Mengambil daftar lokasi COD                                 |                                                                                          |
| POST      | `/locations/`                      | Menambahkan lokasi COD                                      |                                                                                          |
| GET       | `/locations/<uuid:pk>/`            | Mengambil detail lokasi COD                                 | 404 jika tidak ditemukan                                                                 |
| PUT/PATCH | `/locations/<uuid:pk>/`            | Memperbarui lokasi COD                                      | Hanya pembuat atau staff                                                                 |
| DELETE    | `/locations/<uuid:pk>/`            | Menghapus lokasi COD                                        | Hapus permanen, hanya pembuat atau staff. 409 jika masih dipakai jadwal COD              |
| GET       | `/loans/<uuid:loan_id>/schedules/` | Mengambil jadwal COD berdasarkan transaksi peminjaman       | Hanya borrower, pemilik barang, atau superuser (selain itu 404)                          |
| POST      | `/loans/<uuid:loan_id>/schedules/` | Menambahkan jadwal COD                                      | Hanya jika status pinjaman `pending`, `approved`, atau `borrowed` (selain itu 400) |
| GET       | `/schedules/<uuid:pk>/`            | Mengambil detail jadwal COD                                 | Hanya borrower, pemilik barang, atau superuser (selain itu 404)                          |
| PUT/PATCH | `/schedules/<uuid:pk>/`            | Memperbarui jadwal COD                                      | Hanya jika status pinjaman `pending`, `approved`, atau `borrowed` (selain itu 400) |
| DELETE    | `/schedules/<uuid:pk>/`            | Menghapus jadwal COD                                        | Hanya jika status pinjaman `pending` atau `approved` (selain itu 400)                |
| GET       | `/places/`                         | Mencari tempat berdasarkan kata kunci, kategori, dan lokasi | Respons dipaginasi, input tidak valid mengembalikan 400                                  |

**Query Parameters untuk Places:**

| Parameter     | Deskripsi                                                                                  |
| ------------- | ------------------------------------------------------------------------------------------ |
| `keyword`   | Kata kunci pencarian tempat (mencocokkan nama atau alamat)                                 |
| `kind`      | Kategori tempat. `kind=all` berarti tanpa filter                                         |
| `latitude`  | Latitude lokasi pencarian (-90 sampai 90). Harus dikirim bersama `longitude`             |
| `longitude` | Longitude lokasi pencarian (-180 sampai 180). Harus dikirim bersama `latitude`           |
| `radius`    | Radius pencarian dalam meter (1-50000, default 1000). Hanya berlaku jika koordinat dikirim |
| `page`      | Nomor halaman hasil                                                                        |
| `page_size` | Jumlah data per halaman (default 20, maksimum 100)                                         |

Jika koordinat dikirim, hasil diurutkan berdasarkan jarak terdekat. Jika tidak, hasil diurutkan berdasarkan nama.

**Format Respons Places:**

Respons dipaginasi (`CODPlacesPagination`), bukan array polos.

```json
{
  "count": 0,
  "next": null,
  "previous": null,
  "results": []
}
```

**Authentication:** Seluruh endpoint memerlukan autentikasi pengguna (`IsAuthenticated`). Aplikasi menggunakan session cookie, dan request tulis (POST/PUT/PATCH/DELETE) wajib menyertakan header `X-CSRFToken`.

**Kode Error:**

| Kode | Keterangan                                                                       |
| ---- | -------------------------------------------------------------------------------- |
| 400  | Input tidak valid (parameter Places, atau status pinjaman tidak memenuhi syarat) |
| 403  | Tidak terautentikasi atau tidak memiliki izin                                    |
| 404  | Resource tidak ditemukan atau tidak dapat diakses pengguna                       |
| 409  | Lokasi COD tidak dapat dihapus karena masih dipakai jadwal COD                   |

**Catatan:** Daftar ini mendokumentasikan API di Django. Halaman COD Flutter untuk Checkpoint 1 belum memanggil endpoint tersebut.

#### Modul 3 — Transaksi Peminjaman (`/api/loans/`)

| Method            | Endpoint                                 | Akses                                 | Deskripsi                                                                                                         |
| ----------------- | ---------------------------------------- | ------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| `GET`, `HEAD` | `/api/loans/?role=borrower`            | Pengguna login (`IsAuthenticated`)  | Daftar pengajuan milik pengguna sebagai peminjam, mendukung filter `status` dan paginasi `page`.              |
| `GET`, `HEAD` | `/api/loans/?role=lender`              | Pengguna login (`IsAuthenticated`)  | Daftar pengajuan untuk barang milik pengguna, mendukung filter `status` dan paginasi `page`.                  |
| `POST`          | `/api/loans/`                          | Pengguna login dengan reCAPTCHA valid | Mengajukan peminjaman dengan `item`, `start_date`, `due_date`, dan `notes` opsional.                      |
| `GET`, `HEAD` | `/api/loans/<uuid:pk>/`                | Peminjam atau pemilik barang terkait  | Mengambil detail transaksi, status, dan daftar tindakan yang dapat dilakukan pengguna.                            |
| `PATCH`         | `/api/loans/<uuid:pk>/`                | Peminjam terkait                      | Memperbarui tanggal atau catatan pengajuan yang masih berstatus `pending`.                                      |
| `POST`          | `/api/loans/<uuid:pk>/cancel/`         | Peminjam terkait                      | Membatalkan pengajuan yang masih berstatus `pending`.                                                           |
| `POST`          | `/api/loans/<uuid:pk>/approve/`        | Pemilik barang terkait                | Menyetujui pengajuan, membuat barang tidak tersedia, dan menolak pengajuan pending lainnya untuk barang tersebut. |
| `POST`          | `/api/loans/<uuid:pk>/reject/`         | Pemilik barang terkait                | Menolak pengajuan yang masih berstatus `pending`.                                                               |
| `POST`          | `/api/loans/<uuid:pk>/mark-borrowed/`  | Pemilik barang terkait                | Mencatat penyerahan barang dengan mengubah status `approved` menjadi `borrowed`.                              |
| `POST`          | `/api/loans/<uuid:pk>/request-return/` | Peminjam terkait                      | Mengajukan pengembalian barang pada transaksi berstatus `borrowed`.                                             |
| `POST`          | `/api/loans/<uuid:pk>/complete/`       | Pemilik barang terkait                | Mengonfirmasi pengembalian, menyelesaikan transaksi, dan membuat barang tersedia kembali jika belum dihapus.      |

#### Modul 5 — Review, Reputasi & Laporan (`/api/review/`)

Semua endpoint membutuhkan login dengan header `Authorization: Token <key>` (dari `/api/v1/auth/token/`); request tanpa login dijawab `401`. Pengguna lain hanya bisa melihat data publik, sedangkan ulasan dan laporan milik orang lain dijawab `404`.

| Method                         | Endpoint                                     | Deskripsi                                                                                                                                                                             |
| ------------------------------ | -------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `GET`                        | `/api/review/users/<username>/reputation/` | Rata-rata dan distribusi rating, jumlah ulasan, transaksi selesai, Trust Score, dan levelnya.                                                                                         |
| `GET`                        | `/api/review/users/<username>/reviews/`    | Ulasan publik yang diterima pengguna (tanpa yang disembunyikan admin), 5 per halaman (`?page=`).                                                                                    |
| `GET`                        | `/api/review/reviews/mine/`                | Ulasan yang kutulis (`?tab=written`, default) atau kuterima (`?tab=received`), 10 per halaman.                                                                                    |
| `GET`                        | `/api/review/reviews/pending/`             | Transaksi selesai yang belum kuulas.                                                                                                                                                  |
| `POST`                       | `/api/review/loans/<uuid:loan_id>/review/` | Menulis ulasan (`rating` 1–5, `comment` opsional) untuk transaksi selesai; pihak yang dinilai ditentukan server.                                                                 |
| `GET`, `PATCH`, `DELETE` | `/api/review/reviews/<uuid:pk>/`           | Melihat, mengubah, atau menghapus ulasan milik sendiri; ulasan yang disembunyikan admin dijawab `403`.                                                                              |
| `GET`, `POST`              | `/api/review/reports/`                     | Daftar laporanku (`?status=`, 10 per halaman) dan mengirim laporan baru (`target_type`: `item`/`user`/`loan`, `target_id`, `reason`, `description` min. 20 karakter). |
| `GET`, `PATCH`, `DELETE` | `/api/review/reports/<uuid:pk>/`           | Detail laporan; ubah alasan/deskripsi atau batalkan hanya selama status Menunggu (selain itu `403`).                                                                                |
| `GET`                        | `/api/review/reports/choices/`             | Pilihan alasan dan status laporan beserta labelnya.                                                                                                                                   |

Validasi memakai aturan model yang sama dengan versi web: ulasan hanya untuk transaksi berstatus selesai, satu ulasan per pengguna per transaksi, satu laporan aktif per target, dan pengguna tidak bisa melaporkan dirinya atau barangnya sendiri. Galat validasi dijawab `400`.

**Di aplikasi:** menu *Review & Laporan* berisi tiga tab. **Reputasi** menampilkan Trust Score, distribusi rating, ulasan yang diterima, dan pencarian reputasi pengguna lain. **Ulasan** berisi transaksi yang menunggu ulasan, formulir rating bintang, serta ubah dan hapus ulasan. **Laporan** berisi filter status, formulir laporan, detail, ubah, dan pembatalan laporan.

#### Modul 1: Autentikasi & Manajemen Akun (`/api/v1/auth/`)

| Method                                | Endpoint                                  | Akses                                | Deskripsi                                                                                                                                   |
| ------------------------------------- | ----------------------------------------- | ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `POST`                              | `/api/v1/auth/token/`                   | Publik                               | Masuk dengan `username` dan `password`, mengembalikan DRF auth token (`Token <key>`).                                                 |
| `POST`                              | `/api/v1/auth/register/`                | Publik (rate-limited)                | Mendaftarkan akun lokal baru, membuat `UserProfile`, dan langsung mengembalikan token.                                                    |
| `POST`                              | `/api/v1/auth/logout/`                  | Pengguna login (`IsAuthenticated`) | Menghapus token autentikasi aktif di server (`204 No Content`).                                                                           |
| `GET`, `HEAD`                     | `/api/v1/auth/profiles/?q=<kata>`       | Pengguna login (`IsAuthenticated`) | Mencari profil pengguna aktif non-staff berdasarkan kata kunci (mengembalikan `[]` jika `?q=` kosong, tanpa data kontak/alamat privat). |
| `GET`, `HEAD`, `PUT`, `PATCH` | `/api/v1/auth/profiles/me/`             | Pengguna login (`IsAuthenticated`) | Mengambil dan memperbarui profil milik pengguna sendiri beserta ringkasan reputasi & Trust Score.                                           |
| `GET`, `HEAD`                     | `/api/v1/auth/profiles/<str:username>/` | Pengguna login (`IsAuthenticated`) | Detail profil pengguna aktif non-staff berdasarkan `username` beserta ringkasan reputasi.                                                 |
| `POST`                              | `/api/v1/auth/help-requests/`           | Tamu belum login (rate-limited)      | Mengirim permohonan bantuan login / kendala akun dengan respons netral anti-enumeration.                                                    |
| `GET`, `POST`                     | `/api-auth/login/`                      | Publik                               | Route login sesi bawaan *Browsable API* DRF (bukan endpoint JSON untuk Flutter).                                                          |
| `POST`                              | `/api-auth/logout/`                     | Pengguna login                       | Route logout sesi bawaan *Browsable API* DRF (bukan endpoint JSON untuk Flutter).                                                         |

## Menjalankan Proyek Secara Lokal

Dengan Flutter SDK terpasang dan perangkat atau emulator terdeteksi, jalankan dari folder `sharespace_mobile` (PowerShell atau Git Bash):

```sh
flutter pub get
flutter run
```

Untuk memakai backend PWS alih-alih Django lokal:

```sh
flutter run --dart-define=API_BASE_URL=https://maximus-quinn-sharespace.pws.cs.ui.ac.id
```

## Tautan Penting

- [Repositori backend ShareSpace Web](https://github.com/pbp-kelompok-B05/ShareSpace)
- [Situs ShareSpace Web di PWS](https://maximus-quinn-sharespace.pws.cs.ui.ac.id/)
- **Desain Figma mobile:** menyusul.
- **APK:** menyusul setelah rilis.

## Penggunaan AI

### Maximus Quinn Hertada — Modul 5 (Review, Reputasi & Laporan)

- **Alat:** asisten AI Hermes Agent dengan model Claude (Anthropic), dipakai di terminal dan editor.
- **Cara pakai:** AI diminta membaca spesifikasi Proyek Akhir dan BRP lebih dulu, lalu mengerjakan per tahap kecil. Setiap tahap berhenti sebelum commit supaya saya meninjau perubahan. Branch, pesan commit, push, PR, dan merge saya lakukan sendiri.
- **Yang dibantu AI:** API DRF Modul 5 (serializer, view, URL, dan tes di repositori Django), model dan `ReviewService` Flutter, tiga tab halaman Review beserta formulirnya, widget test, dokumentasi endpoint di README, serta draf komentar review PR anggota lain.
- **Keputusan saya:** cakupan modul mengikuti PTS; aturan bisnis (ulasan hanya untuk transaksi selesai, laporan hanya bisa diubah selama Menunggu) memakai aturan model yang sama dengan versi web; login memakai token dari Modul 1 agar seragam dengan modul lain.
- **Verifikasi:** tes Django app `review` dan suite penuh, `flutter test` dan `flutter analyze`, serta uji `ReviewService` langsung ke server Django lokal (tulis ulasan, ubah, laporan 400/201, hapus, dan token salah → 401).
- **Keterbatasan dan koreksi:** widget test menemukan bug `setState` pada tombol refresh dan filter, lalu sudah diperbaiki. AI sempat salah menyimpulkan tes `authentication` macet, padahal hanya lambat karena hashing password. AI juga sempat memformat ulang file modul lain dengan `dart format`; perubahan itu dibatalkan sebelum commit. Tampilan di perangkat tetap saya cek manual.
