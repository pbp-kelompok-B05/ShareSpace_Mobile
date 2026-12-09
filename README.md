# ShareSpace Mobile ♻️

**Proyek Akhir Semester Pemrograman Berbasis Platform — Kelompok B05**

**Tema:** Sustainable Living — Waste Management & Conscious Shopping

## Daftar Isi

1. [Tautan Penting](#tautan-penting)
2. [Deskripsi Aplikasi](#deskripsi-aplikasi)
3. [Anggota Kelompok](#anggota-kelompok)
4. [Daftar Modul dan Pembagian Kerja](#daftar-modul-dan-pembagian-kerja)
5. [Peran Pengguna](#peran-pengguna)
6. [Alur Integrasi Mobile dan Web](#alur-integrasi-mobile-dan-web)
7. [Daftar Endpoint DRF](#daftar-endpoint-drf)
8. [Detail Implementasi Flutter](#detail-implementasi-flutter)
9. [Menjalankan Proyek Secara Lokal](#menjalankan-proyek-secara-lokal)
10. [Penggunaan AI](#penggunaan-ai)

## Tautan Penting

| | Tautan |
| --- | --- |
| APK terbaru | [Unduh `sharespace.apk`](https://github.com/pbp-kelompok-B05/ShareSpace_Mobile/releases/latest/download/sharespace.apk) · [semua rilis](https://github.com/pbp-kelompok-B05/ShareSpace_Mobile/releases) |
| Desain Figma | [Folder desain ShareSpace Mobile](https://www.figma.com/files/folder/655547835) |
| Video promosi (bonus) | [Tonton di Google Drive](https://drive.google.com/file/d/1jFwJB0m0xwOVGkPsuMzUjQeqXSVRjW_o/view?usp=sharing) |
| Situs web (PWS) | [maximus-quinn-sharespace.pws.cs.ui.ac.id](https://maximus-quinn-sharespace.pws.cs.ui.ac.id/) |
| Repositori backend | [pbp-kelompok-B05/ShareSpace](https://github.com/pbp-kelompok-B05/ShareSpace) |

APK dibangun otomatis oleh GitHub Actions (`.github/workflows/main.yaml`) setiap ada push ke `main`, dengan `API_BASE_URL` mengarah ke PWS, lalu diterbitkan sebagai GitHub Release.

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

Semua request yang membutuhkan login memakai DRF Token: aplikasi masuk lewat `POST /api/v1/auth/token/`, menyimpan token di `AuthState`, lalu mengirim header `Authorization: Token <key>` ke setiap modul.

## Daftar Endpoint DRF

### Modul 1 — Autentikasi & Manajemen Akun (`/api/v1/auth/`)

| Method | Endpoint | Akses | Deskripsi |
| --- | --- | --- | --- |
| `POST` | `/api/v1/auth/token/` | Publik | Masuk dengan `username` dan `password`, mengembalikan DRF auth token (`Token <key>`). |
| `POST` | `/api/v1/auth/register/` | Publik (rate-limited) | Mendaftarkan akun lokal baru, membuat `UserProfile`, dan langsung mengembalikan token. |
| `POST` | `/api/v1/auth/google/` | Publik (rate-limited) | Menukar Google ID Token (`credential`) menjadi DRF auth token melalui `GoogleAuthBackend`. |
| `POST` | `/api/v1/auth/logout/` | Pengguna login (`IsAuthenticated`) | Menghapus token autentikasi aktif di server (`204 No Content`). |
| `POST` | `/api/v1/auth/deactivate/` | Pengguna login (`IsAuthenticated`) | Menonaktifkan akun pengguna (`is_active = False`) dan menghapus token aktif (`200`, berisi pesan konfirmasi). |
| `GET`, `HEAD` | `/api/v1/auth/profiles/?q=<kata>` | Pengguna login (`IsAuthenticated`) | Mencari profil pengguna aktif non-staff berdasarkan kata kunci (mengembalikan `[]` jika `?q=` kosong, tanpa data kontak/alamat privat). |
| `GET`, `HEAD`, `PUT`, `PATCH` | `/api/v1/auth/profiles/me/` | Pengguna login (`IsAuthenticated`) | Mengambil dan memperbarui profil milik pengguna sendiri beserta ringkasan reputasi & Trust Score. |
| `GET`, `HEAD` | `/api/v1/auth/profiles/<str:username>/` | Pengguna login (`IsAuthenticated`) | Detail profil pengguna aktif non-staff berdasarkan `username` beserta ringkasan reputasi. |
| `POST` | `/api/v1/auth/help-requests/` | Tamu belum login (rate-limited) | Mengirim permohonan bantuan login / kendala akun dengan respons netral anti-enumeration. |
| `GET`, `POST` | `/api-auth/login/` | Publik | Route login sesi bawaan *Browsable API* DRF (bukan endpoint JSON untuk Flutter). |
| `POST` | `/api-auth/logout/` | Pengguna login | Route logout sesi bawaan *Browsable API* DRF (bukan endpoint JSON untuk Flutter). |

### Modul 2 — Katalog & Manajemen Barang (`/api/v1/items/`)

| Method | Endpoint | Akses | Deskripsi |
| --- | --- | --- | --- |
| `GET`, `HEAD` | `/api/v1/items/` | Publik | Daftar barang yang tampil di katalog. |
| `POST` | `/api/v1/items/` | Pengguna login | Menambahkan barang milik akun tersebut. |
| `GET`, `HEAD` | `/api/v1/items/mine/` | Pengguna login | Daftar barang milik akun yang sedang login. |
| `GET`, `HEAD` | `/api/v1/items/<int:item_id>/` | Publik untuk barang yang tampil di katalog | Detail barang. |
| `PUT`, `PATCH`, `DELETE` | `/api/v1/items/<int:item_id>/` | Pemilik barang atau staff | Memperbarui atau menghapus barang. |

### Modul 3 — Transaksi Peminjaman (`/api/loans/`)

| Method | Endpoint | Akses | Deskripsi |
| --- | --- | --- | --- |
| `GET`, `HEAD` | `/api/loans/?role=borrower` | Pengguna login (`IsAuthenticated`) | Daftar pengajuan milik pengguna sebagai peminjam, mendukung filter `status` dan paginasi `page`. |
| `GET`, `HEAD` | `/api/loans/?role=lender` | Pengguna login (`IsAuthenticated`) | Daftar pengajuan untuk barang milik pengguna, mendukung filter `status` dan paginasi `page`. |
| `POST` | `/api/loans/` | Pengguna login dengan reCAPTCHA valid | Mengajukan peminjaman dengan `item`, `start_date`, `due_date`, dan `notes` opsional. |
| `GET`, `HEAD` | `/api/loans/<uuid:pk>/` | Peminjam atau pemilik barang terkait | Mengambil detail transaksi, status, dan daftar tindakan yang dapat dilakukan pengguna. |
| `PATCH` | `/api/loans/<uuid:pk>/` | Peminjam terkait | Memperbarui tanggal atau catatan pengajuan yang masih berstatus `pending`. |
| `POST` | `/api/loans/<uuid:pk>/cancel/` | Peminjam terkait | Membatalkan pengajuan yang masih berstatus `pending`. |
| `POST` | `/api/loans/<uuid:pk>/approve/` | Pemilik barang terkait | Menyetujui pengajuan, membuat barang tidak tersedia, dan menolak pengajuan pending lainnya untuk barang tersebut. |
| `POST` | `/api/loans/<uuid:pk>/reject/` | Pemilik barang terkait | Menolak pengajuan yang masih berstatus `pending`. |
| `POST` | `/api/loans/<uuid:pk>/mark-borrowed/` | Pemilik barang terkait | Mencatat penyerahan barang dengan mengubah status `approved` menjadi `borrowed`. |
| `POST` | `/api/loans/<uuid:pk>/request-return/` | Peminjam terkait | Mengajukan pengembalian barang pada transaksi berstatus `borrowed`. |
| `POST` | `/api/loans/<uuid:pk>/complete/` | Pemilik barang terkait | Mengonfirmasi pengembalian, menyelesaikan transaksi, dan membuat barang tersedia kembali jika belum dihapus. |
| `GET` | `/loans/mobile/recaptcha/` | Publik | Halaman HTML reCAPTCHA untuk klien mobile (bukan endpoint JSON). Menghasilkan token untuk `g-recaptcha-response` pada `POST /api/loans/`. Flutter Web memakai `?platform=web`. |

### Modul 4 — Lokasi COD & Jadwal Pengambilan (`/api/cod/`)

Endpoint berikut tersedia di backend Django ShareSpace.

**Base URL:**
```text
/api/cod/
```

Path di atas digabung dengan base URL PWS, atau `http://10.0.2.2:8000` jika aplikasi dijalankan di emulator Android.

**Daftar Endpoint:**

| Method | Endpoint | Deskripsi | Catatan |
|---|---|---|---|
| GET | `/locations/` | Mengambil daftar lokasi COD | |
| POST | `/locations/` | Menambahkan lokasi COD | |
| GET | `/locations/<uuid:pk>/` | Mengambil detail lokasi COD | 404 jika tidak ditemukan |
| PUT/PATCH | `/locations/<uuid:pk>/` | Memperbarui lokasi COD | Hanya pembuat atau staff |
| DELETE | `/locations/<uuid:pk>/` | Menghapus lokasi COD | Hapus permanen, hanya pembuat atau staff. 409 jika masih dipakai jadwal COD |
| GET | `/loans/<uuid:loan_id>/schedules/` | Mengambil jadwal COD berdasarkan transaksi peminjaman | Hanya borrower, pemilik barang, atau superuser (selain itu 404) |
| POST | `/loans/<uuid:loan_id>/schedules/` | Menambahkan jadwal COD | Hanya jika status pinjaman `pending`, `approved`, atau `borrowed` (selain itu 400) |
| GET | `/schedules/<uuid:pk>/` | Mengambil detail jadwal COD | Hanya borrower, pemilik barang, atau superuser (selain itu 404) |
| PUT/PATCH | `/schedules/<uuid:pk>/` | Memperbarui jadwal COD | Hanya jika status pinjaman `pending`, `approved`, atau `borrowed` (selain itu 400) |
| DELETE | `/schedules/<uuid:pk>/` | Menghapus jadwal COD | Hanya jika status pinjaman `pending` atau `approved` (selain itu 400) |
| GET | `/places/` | Mencari tempat berdasarkan kata kunci, kategori, dan lokasi | Respons dipaginasi, input tidak valid mengembalikan 400 |

**Query Parameters untuk Places:**

| Parameter | Deskripsi |
|---|---|
| `keyword` | Kata kunci pencarian tempat (mencocokkan nama atau alamat) |
| `kind` | Kategori tempat. `kind=all` berarti tanpa filter |
| `latitude` | Latitude lokasi pencarian (-90 sampai 90). Harus dikirim bersama `longitude` |
| `longitude` | Longitude lokasi pencarian (-180 sampai 180). Harus dikirim bersama `latitude` |
| `radius` | Radius pencarian dalam meter (1-50000, default 1000). Hanya berlaku jika koordinat dikirim |
| `page` | Nomor halaman hasil |
| `page_size` | Jumlah data per halaman (default 20, maksimum 100) |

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

**Authentication:** Seluruh endpoint memerlukan autentikasi pengguna (`IsAuthenticated`). Aplikasi mobile mengirim header `Authorization: Token <key>`; situs web memakai session cookie dan `X-CSRFToken`.

**Kode Error:**

| Kode | Keterangan |
|---|---|
| 400 | Input tidak valid (parameter Places, atau status pinjaman tidak memenuhi syarat) |
| 401 | Belum login atau token tidak valid |
| 403 | Tidak memiliki izin |
| 404 | Resource tidak ditemukan atau tidak dapat diakses pengguna |
| 409 | Lokasi COD tidak dapat dihapus karena masih dipakai jadwal COD |

**Di aplikasi:** menu *Lokasi COD & Jadwal* menampilkan peta lokasi COD, pencarian rekomendasi tempat, tambah/ubah/hapus lokasi dengan memilih titik di peta, serta pengelolaan jadwal pengambilan dan pengembalian per transaksi.

### Modul 5 — Review, Reputasi & Laporan (`/api/review/`)

Semua endpoint membutuhkan login dengan header `Authorization: Token <key>` (dari `/api/v1/auth/token/`); request tanpa login dijawab `401`. Pengguna lain hanya bisa melihat data publik, sedangkan ulasan dan laporan milik orang lain dijawab `404`.

| Method | Endpoint | Deskripsi |
| --- | --- | --- |
| `GET` | `/api/review/users/<username>/reputation/` | Rata-rata dan distribusi rating, jumlah ulasan, transaksi selesai, Trust Score, dan levelnya. |
| `GET` | `/api/review/users/<username>/reviews/` | Ulasan publik yang diterima pengguna (tanpa yang disembunyikan admin), 5 per halaman (`?page=`). |
| `GET` | `/api/review/reviews/mine/` | Ulasan yang kutulis (`?tab=written`, default) atau kuterima (`?tab=received`), 10 per halaman. |
| `GET` | `/api/review/reviews/pending/` | Transaksi selesai yang belum kuulas. |
| `POST` | `/api/review/loans/<uuid:loan_id>/review/` | Menulis ulasan (`rating` 1–5, `comment` opsional) untuk transaksi selesai; pihak yang dinilai ditentukan server. |
| `GET`, `PATCH`, `DELETE` | `/api/review/reviews/<uuid:pk>/` | Melihat, mengubah, atau menghapus ulasan milik sendiri; ulasan yang disembunyikan admin dijawab `403`. |
| `GET`, `POST` | `/api/review/reports/` | Daftar laporanku (`?status=`, 10 per halaman) dan mengirim laporan baru (`target_type`: `item`/`user`/`loan`, `target_id`, `reason`, `description` min. 20 karakter). |
| `GET`, `PATCH`, `DELETE` | `/api/review/reports/<uuid:pk>/` | Detail laporan; ubah alasan/deskripsi atau batalkan hanya selama status Menunggu (selain itu `403`). |
| `GET` | `/api/review/reports/choices/` | Pilihan alasan dan status laporan beserta labelnya. |

Validasi memakai aturan model yang sama dengan versi web: ulasan hanya untuk transaksi berstatus selesai, satu ulasan per pengguna per transaksi, satu laporan aktif per target, dan pengguna tidak bisa melaporkan dirinya atau barangnya sendiri. Galat validasi dijawab `400`.

**Di aplikasi:** menu *Review & Laporan* berisi tiga tab. **Reputasi** menampilkan Trust Score, distribusi rating, ulasan yang diterima, dan pencarian reputasi pengguna lain. **Ulasan** berisi transaksi yang menunggu ulasan, formulir rating bintang, serta ubah dan hapus ulasan. **Laporan** berisi filter status, formulir laporan, detail, ubah, dan pembatalan laporan.

## Detail Implementasi Flutter

### Modul 2 — Katalog & Manajemen Barang

Penanggung jawab: Matthew Raeann Alexandra. Kode ada di `lib/features/items/`, test di `test/features/items/`. Data barang tetap berada di web; app hanya memanggil endpoint DRF Modul 2 di atas.

#### Fitur

| Fitur | Endpoint yang dipanggil | Keterangan |
| --- | --- | --- |
| Katalog | `GET /api/v1/items/` | Daftar barang, tarik untuk menyegarkan. Pencarian (jeda 400 ms setelah ketikan terakhir), chip kategori, serta filter kondisi, hanya yang tersedia, dan urutan di bottom sheet. Filter diproses oleh server. |
| Detail barang | `GET /api/v1/items/<id>/` | Data dari daftar langsung tampil, lalu dimuat ulang dari server. Tata letak dua kolom pada layar lebar. |
| Tambah dan edit barang | `POST /api/v1/items/`, `PATCH /api/v1/items/<id>/` | Validasi di klien (nama 3-100, deskripsi 20-1000, URL foto http/https maksimal 500 karakter). Error 400 dari server ditampilkan di bawah field yang bersangkutan. |
| Hapus barang | `DELETE /api/v1/items/<id>/` | Dialog konfirmasi di halaman detail maupun lewat gestur geser kartu pada tab Barang Saya (optimistic UI dengan rollback otomatis bila gagal). Penghapusan bersifat soft delete di backend. |
| Barang Saya | `GET /api/v1/items/mine/` | Tab di halaman katalog, memakai filter yang sama. Menampilkan ajakan masuk (dengan tombol `Masuk` bila callback login disuntikkan) saat belum login. |

Tampilan & performa: daftar katalog memakai 1, 2, atau 3 kolom sesuai lebar layar (ponsel dan tablet), kartu muncul bergantian dengan animasi singkat, dan kartu memberi umpan balik saat ditekan. Pengaturan "kurangi animasi" dari sistem dihormati. Pembaruan tambah/edit/hapus diterapkan langsung ke daftar (optimistic UI) sambil menyinkronkan di latar belakang, dan daftar terakhir disimpan di cache memori agar tetap tampil dengan banner pemberitahuan saat jaringan bermasalah.

Aturan yang tercermin di UI (backend tetap yang memutuskan):

- Status dipinjam hanya ditampilkan sebagai badge; pemilik tidak bisa mengubahnya.
- Barang yang sedang dipinjam tidak bisa diedit atau dihapus: tombolnya disembunyikan dan alasannya ditampilkan.
- Foto memakai `image_url` (opsional, tanpa unggah file). Jika kosong atau gagal dimuat, tampil ikon pengganti per kategori.
- Setiap pemanggilan jaringan punya keadaan memuat, error dengan tombol coba lagi, dan data kosong. Respons 403, 404, 405, 429, dan gangguan jaringan diterjemahkan menjadi pesan berbahasa Indonesia.

#### Struktur kode

```text
lib/features/items/
  data/            model Item, ItemDraft + validator, pilihan filter, ItemCache, ItemService (HTTP + JSON)
  presentation/    halaman katalog, detail, form, filter bar, dan widget bersama
```

Lapisan `data/` tidak bergantung pada widget, sehingga diuji terpisah dengan HTTP client palsu (tanpa server Django).

#### Status dan keterbatasan

- `ItemsPage` sudah tersambung dengan `AuthState` (Modul 1) di `AppShell`: header `Authorization: Token <token>` disuntikkan lewat `authHeaders`, tombol `Masuk` pada tab Barang Saya serta FAB `Tambah barang` (saat belum login) mengarah ke layar login, dan tombol Edit/Hapus disembunyikan bagi tamu belum login maupun pengguna non-pemilik berdasarkan `isAuthenticated`, `currentUserId`, dan `currentUsername`. `ItemService` menangani respons `401` (`TokenAuthentication`) maupun `403` (`SessionAuthentication` / bukan pemilik).
- Di sisi backend Django, endpoint `/api/v1/items/` mendukung `TokenAuthentication` (untuk aplikasi mobile) sekaligus `SessionAuthentication` + CSRF (untuk situs web).
- Cache bersifat sementara di memori (hilang saat aplikasi ditutup penuh); unggah foto tidak termasuk cakupan saat ini.

#### Menjalankan test Modul 2

```sh
flutter test test/features/items
```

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

## Penggunaan AI

### Azka Nur Jauhar — Modul 1 (Autentikasi & Manajemen Akun)

- **Alat:** Antigravity dengan model Gemini, digunakan pada editor dan terminal.
- **Cara pakai:** AI diminta menganalisis panduan Proyek Akhir Semester, rubrik BRP, serta acuan Tutorial 07 sampai 10 PBP terlebih dahulu sebelum menyusun rencana bertahap (Checkpoint 1 API DRF -> alur autentikasi token -> remake UI -> integrasi API -> audit keamanan & keselarasan web -> Google OAuth & nonaktifkan akun). Setiap tahap diverifikasi melalui pengujian otomatis dan ditinjau sebelum commit maupun Pull Request.
- **Yang dibantu AI:** implementasi endpoint DRF Modul 1 (`/api/v1/auth/token/`, `/register/`, `/google/`, `/logout/`, `/deactivate/`, `/profiles/`, `/profiles/me/`, `/help-requests/`) beserta rate limit dan unit test di repositori Django; pembuatan `AuthApiClient`, `AuthState` (dengan cache profil), `AuthGuard` (`ensureLoggedIn`), `GoogleOAuthService`, model `UserProfile`, serta halaman `LoginScreen`, `RegisterScreen`, `AuthProfilePage`, `AuthProfileFormPage`, `AuthHelpFormPage`, dan `PublicProfilesScreen`; unit dan widget test; serta pembaruan tabel endpoint dan draf komentar review PR anggota lain.
- **Keputusan saya:** menjadikan `TokenAuthentication` dan `Provider` (pola Tutorial 10) sebagai fondasi autentikasi lintas modul; meminta seluruh implementasi tetap mengikuti pola tutorial tanpa library eksternal di luar kebutuhan; memisahkan commit secara bertahap; memutuskan pencarian pengguna bersifat *search-only*, wajib login mengikuti `@login_required` web, serta menyembunyikan akun `is_staff`/`is_superuser`; menyelaraskan label, tanggal bergabung (`date_joined`), sesi login terakhir (`last_login`), dan alur nonaktifkan akun dengan ShareSpace Web; menambahkan dukungan Google OAuth; serta memutuskan menjaga moderasi admin dan SSO UI tetap di versi web setelah uji coba WebView CAS 2.0 di emulator menunjukkan halaman login berulang tanpa redirect balik.
- **Verifikasi:** menjalankan `manage.py check` dan `manage.py test authentication.tests_api` (20/20 lulus) pada backend Django, `dart format`, `flutter analyze` (0 issue pada Modul 1), dan `flutter test test/auth_flow_test.dart test/auth_screens_test.dart` (13/13 lulus) pada Flutter, serta pengujian manual end-to-end (termasuk Google Sign-In di Android Emulator) terhadap server Django lokal.
- **Keterbatasan dan koreksi:** pada tahap awal, AI sempat membiarkan `ApiConfig.baseUrl` hardcoded ke `10.0.2.2` sehingga request timeout saat diuji di Chrome (dikoreksi menjadi deteksi platform otomatis sambil tetap mendukung `--dart-define`), dan sempat lupa menambahkan `10.0.2.2` ke `ALLOWED_HOSTS` Django sehingga emulator menerima HTTP 400. AI juga sempat membuka endpoint `/api/v1/auth/profiles/` secara publik dan menampilkan daftar seluruh akun termasuk `admin`/`superuser` (dikoreksi menjadi wajib login, *search-only*, dan mengecualikan akun `staff`/`superuser`), serta mengubah `trust_score: null` pada pengguna baru menjadi `0 / 100` (dikoreksi menjadi `-` agar sesuai versi web). Selain itu, pengujian dan inspeksi manual menemukan *RenderFlex overflow* pada `DropdownButtonFormField`, `pumpAndSettle` timeout karena `_isSubmitting` belum dimatikan sebelum dialog tampil, `Duplicate keys found` pada `AnimatedSwitcher` saat transisi cepat, serta kendala WebView CAS 2.0 untuk SSO UI (semuanya diperbaiki atau dibersihkan sebelum pengumpulan).

### Matthew Raeann Alexandra — Modul 2 (Katalog & Manajemen Barang)

- **Alat yang digunakan:** Claude Code (Claude Desktop) dan Antigravity (Gemini).
- **Cakupan bantuan AI:** perancangan kerangka awal aplikasi (`AppShell`, `AppDrawer`, `AppTheme`, `ApiConfig`), implementasi lapisan data (`Item`, `ItemDraft`, `ItemCache`, `ItemService`) dan UI Modul 2 (`ItemsPage`, `ItemDetailPage`, `ItemFormPage`, `ItemsFilterBar`, `ItemsListView`), penyusunan unit/widget test dengan `MockClient`, integrasi `AuthState` di `AppShell`, serta asistensi review PR.
- **Verifikasi & keterbatasan:** seluruh kode ditinjau, disesuaikan dengan kontrak serializer/view Django di repo `ShareSpace`, dan diverifikasi melalui `flutter analyze` serta rangkaian `flutter test`. Beberapa koreksi yang ditemukan saat pengujian (mis. `PopScope.canPop` saat form berubah, `ParentDataWidget` pada tata letak satu kolom, dan penyesuaian penanganan `401`/`403`) diperbaiki sebelum penggabungan ke `dev`.

### Fadhil Abdurrohman — Modul 3 (Loan Transaction)

- **Alat:** asisten AI ChatGPT dan Claude, digunakan sebagai pendamping selama pengembangan modul Loan pada Flutter.
- **Cara pakai:** AI diminta membantu memahami struktur API backend Django REST Framework dan meninjau kebutuhan model data sebelum implementasi. Pengerjaan dilakukan secara bertahap, mulai dari model, integrasi service, hingga alur transaksi peminjaman. Setiap perubahan ditinjau kembali sebelum dimasukkan ke commit.
- **Yang dibantu AI:** merancang struktur model `LoanRequest` dan `LoanSchedule`, mengimplementasikan pemetaan JSON menggunakan `fromJson()`, membantu memahami atribut transaksi peminjaman, integrasi `LoanService` dengan API, validasi formulir pengajuan, serta penanganan respons dan error dari backend.
- **Keputusan saya:** struktur model mengikuti respons API Django REST Framework agar konsisten antara frontend dan backend. Data transaksi mencakup identitas barang, pemilik, peminjam, tanggal peminjaman, status transaksi, permintaan pengembalian, dan tindakan yang tersedia. Informasi jadwal COD dipisahkan ke dalam model `LoanSchedule` agar tanggung jawab masing-masing model tetap jelas.
- **Verifikasi:** melakukan pemeriksaan kesesuaian pemetaan atribut JSON dengan respons API, meninjau integrasi model dengan `LoanService` dan halaman peminjaman, serta menggunakan unit test dan widget test pada modul Loan untuk membantu memeriksa perilaku aplikasi.
- **Keterbatasan dan koreksi:** saran AI tidak selalu sesuai dengan struktur respons backend dan implementasi yang sudah ada. Beberapa bagian perlu disesuaikan kembali, terutama terkait tipe data, atribut nullable, parsing tanggal, dan penanganan respons API. Seluruh perubahan tetap ditinjau secara manual sebelum digunakan.
- **Link chat AI:**
  - https://chatgpt.com/share/6b194be7-0b14-83ec-88cf-5c45cd9e130c
  - https://claude.ai/share/55104658-69d6-4886-a3b4-b7f7e4e11478

### Muhammad Taufiq Ramadhan — Modul 4 (Lokasi COD & Jadwal Pengambilan)

**Alat yang digunakan:** Claude (Anthropic) dan Gemini Ai melalui antarmuka chat, selama pengerjaan
Modul 4 (Lokasi COD & Jadwal Pengambilan) Proyek ShareSpace.

| Bagian pekerjaan | Bantuan AI | Peran penulis |
|---|---|---|
| Debugging peta dan pencarian tempat (Overpass API, tile Leaflet) | Menganalisis tangkapan layar dan log galat (timeout, 406, 502/504, 403 tile, 404 skrip CDN), serta mengusulkan perbaikan (referrer policy, versi library yang dipatok, penggantian tile ke OpenFreeMap) | Menjalankan setiap uji, mengirim hasilnya, dan menerapkan atau menolak usulan |
| Rancangan penyimpanan data tempat | Mengusulkan pendekatan *pre-fetching* ke database sendiri, serta menulis draf model `Place`, skrip pengunduh data, *management command* `import_places`, dan view pencarian terdekat (bounding box + Haversine) dengan kategori minimarket, mall, dan tempat ibadah | Memutuskan pendekatan, menjalankan pengunduhan dan impor, menyesuaikan dengan proyek, dan memverifikasi data di PWS lewat endpoint API |
| Aplikasi Flutter | Menulis draf model Dart (`CodLocation`, `Place`) dan klien API, serta memperbaiki galat kompilasi pada `cod_api_client.dart` (argumen tipe generik hilang) | Menyesuaikan dengan struktur folder dan konvensi kelompok, menyambungkan ke endpoint DRF, dan menguji di aplikasi |
| Endpoint DRF & halaman web Django | Membantu menyusun serializer dan endpoint DRF untuk CRUD lokasi, pencarian tempat, dan jadwal peminjaman (/api/cod/...), serta draf template HTML MVT dengan tampilan peta Leaflet | Menyesuaikan logika dengan modul peminjaman kelompok, menguji seluruh alur CRUD di peramban dan API, serta memverifikasi integrasinya |

**Pernyataan:** Seluruh keluaran AI telah ditinjau, diuji, dan disesuaikan oleh penulis.
Tanggung jawab atas hasil akhir ada pada penulis.

#### Kekurangan dan keterbatasan AI yang ditemui

1. **Tidak dapat menjalankan atau menguji kode di proyek.** AI tidak punya akses ke
   repositori, PWS, atau lingkungan Flutter/Django kami, sehingga semua kode Django dan
   Dart belum pernah dikompilasi atau dijalankan oleh AI. Contohnya, kode klien API
   sempat berisi galat kompilasi yang baru ketahuan setelah dijalankan penulis.
2. **Diagnosis awal bisa keliru.** Galat Overpass mula-mula dikira karena server sibuk.
   Setelah diuji, ternyata ada penolakan karena identitas klien (HTTP 406), lalu
   server memang bermasalah (502/504), sehingga solusi akhirnya berganti ke database
   sendiri. AI juga sempat menyatakan bahwa endpoint dapat dibaca tanpa login, padahal
   itu hanya terlihat benar karena browser sedang login.
3. **Menebak informasi yang tidak ada di depannya.** Alamat endpoint dan nama parameter
   pencarian (`category/lat/lon`) yang diusulkan ternyata berbeda dari yang dipakai
   backend (`kind/latitude/longitude`), dan struktur folder yang diusulkan awalnya tidak
   sesuai dengan konvensi kelompok. Kesalahan baru terlihat setelah dibandingkan dengan
   dokumentasi dan kode asli.
4. **Informasi bisa kedaluwarsa atau belum terverifikasi.** Status server publik,
   versi library, dan kebijakan layanan eksternal (tile peta, Overpass) dapat berubah,
   sehingga beberapa usulan harus dicek ulang.
5. **Kode meyakinkan belum tentu benar.** Hasil AI tetap perlu *code review*, uji,
   dan pemeriksaan keamanan (kredensial, `DEBUG`, token), serta pemahaman penulis atas
   kode yang dikumpulkan.

**Link chat AI**
- https://claude.ai/share/33009b08-83ca-4ae3-902f-240a3181684f
- https://share.gemini.google/YB0xUQB9eNFO

### Maximus Quinn Hertada — Modul 5 (Review, Reputasi & Laporan)

- **Alat:** asisten AI Hermes Agent dengan model Claude (Anthropic), dipakai di terminal dan editor.
- **Cara pakai:** AI diminta membaca spesifikasi Proyek Akhir dan BRP lebih dulu, lalu mengerjakan per tahap kecil. Setiap tahap berhenti sebelum commit supaya saya meninjau perubahan. Branch, pesan commit, push, PR, dan merge saya lakukan sendiri.
- **Yang dibantu AI:** API DRF Modul 5 (serializer, view, URL, dan tes di repositori Django), model dan `ReviewService` Flutter, tiga tab halaman Review beserta formulirnya, widget test, dokumentasi endpoint di README, serta draf komentar review PR anggota lain.
- **Keputusan saya:** cakupan modul mengikuti PTS; aturan bisnis (ulasan hanya untuk transaksi selesai, laporan hanya bisa diubah selama Menunggu) memakai aturan model yang sama dengan versi web; login memakai token dari Modul 1 agar seragam dengan modul lain.
- **Verifikasi:** tes Django app `review` dan suite penuh, `flutter test` dan `flutter analyze`, serta uji `ReviewService` langsung ke server Django lokal (tulis ulasan, ubah, laporan 400/201, hapus, dan token salah → 401).
- **Keterbatasan dan koreksi:** widget test menemukan bug `setState` pada tombol refresh dan filter, lalu sudah diperbaiki. AI sempat salah menyimpulkan tes `authentication` macet, padahal hanya lambat karena hashing password. AI juga sempat memformat ulang file modul lain dengan `dart format`; perubahan itu dibatalkan sebelum commit. Tampilan di perangkat tetap saya cek manual.
