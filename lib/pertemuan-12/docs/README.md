# Laporan Praktikum Pertemuan 12

## Dashboard Admin TabungKu dengan Laravel dan Filament

| Item | Keterangan |
|---|---|
| Mata kuliah | Pemrograman Mobile |
| Pertemuan | 12 |
| Topik | Dashboard admin, kategori dinamis, dan integrasi satu database |
| Proyek | TabungKu Cloud |
| Tanggal pengujian | 14 Desember 2026 |
| Status | Selesai — seluruh Bagian A–I dan Tugas lulus pengujian |

Dokumen ini merupakan laporan hasil pengerjaan Pertemuan 12. Seluruh bukti
pengujian (keluaran `flutter analyze`, `flutter test`, `php artisan test`, uji
API, dan uji ujung ke ujung) dirangkum langsung di sini. Folder `assets` dan
`bukti` tidak lagi disertakan agar dokumentasi Pertemuan 12 cukup dibaca dari
folder `docs` ini dan [README Pertemuan 12](../README.md).

---

## 1. Latar Belakang

Pada pertemuan-pertemuan sebelumnya, daftar kategori pengeluaran TabungKu
ditulis tetap di dalam kode Flutter (id 1–5: Makan, Transport, Belajar, Hiburan,
Lainnya). Cara ini menyulitkan penambahan kategori baru karena pengguna tidak
dapat mengubahnya tanpa membangun ulang aplikasi.

Pertemuan 12 memindahkan kategori menjadi data yang dikelola admin melalui
dashboard web. Aplikasi Flutter, API FastAPI, dan dashboard Laravel memakai
**satu database MySQL yang sama**: tabel domain dimiliki migrasi Alembic,
sedangkan Laravel hanya mengelola tabel miliknya sendiri.

## 2. Tujuan

1. Membuat tabel `kategori` beserta migrasi data dari kolom teks lama ke
   `kategori_id`.
2. Menyediakan endpoint `GET /kategori` dan validasi kategori pada transaksi
   kegiatan.
3. Menampilkan kategori dinamis di aplikasi Flutter, termasuk kategori lama
   yang sudah dinonaktifkan.
4. Membangun dashboard admin Laravel 13 + Filament 5 dengan tiga Resource:
   Kategori, Kegiatan, dan Pengguna.
5. Menambahkan widget statistik, dua grafik, dan filter tabel Kegiatan.
6. Membuktikan hasil integrasi melalui enam skenario ujung ke ujung.

## 3. Ruang Lingkup Pekerjaan

| Bagian | Pekerjaan | Status |
|---|---|---|
| A–B | Tabel `kategori`, migrasi Alembic `0003`, migrasi data, `GET /kategori`, validasi, laporan per kategori | Selesai |
| C | Kategori dinamis di Flutter (`Kategori`, `KategoriApi`, `daftarKategori()`, chip `FutureBuilder`) | Selesai |
| D–F | Layanan `admin` di Docker Compose, Laravel 13 + Filament 5, login tabel `admins` | Selesai |
| G | Model Eloquent untuk tabel milik Alembic | Selesai |
| H | Tiga Resource Filament dan branding **TabungKu Admin** | Selesai |
| I | Enam skenario ujung ke ujung | Selesai |
| Tugas | `StatsOverviewWidget`, grafik donat, grafik garis, filter Kegiatan, feature test | Selesai |
| Latihan Mandiri | Pencarian email + total pengeluaran, bulk action kategori, terjemahan validasi, alasan `ToggleColumn` | Selesai |

## 4. Arsitektur Sistem

```text
                    +---------------------------+
                    |        MySQL 8            |
                    |  users, kategori,         |
                    |  kegiatan, admins, ...    |
                    +------------+--------------+
                                 |
             +-------------------+-------------------+
             |                                       |
   +---------v----------+                 +----------v-----------+
   | FastAPI + Alembic  |                 | Laravel 13 + Filament|
   | (port 8000)        |                 | (port 8080)          |
   +---------+----------+                 +----------+-----------+
             |                                       |
   +---------v----------+                 +----------v-----------+
   | Flutter mobile     |                 | Browser admin        |
   | (API / SQLite)     |                 | /admin               |
   +--------------------+                 +----------------------+
```

Poin penting:

- Tabel `users`, `kategori`, dan `kegiatan` **tidak** dibuat oleh Laravel;
  tabel tersebut dimiliki Alembic/FastAPI.
- Laravel hanya membuat `admins`, `sessions`, `cache`, dan `jobs`.
- Model Eloquent memakai atribut `#[Table(...)]` dan `#[Fillable(...)]` untuk
  memetakan tabel yang sudah ada.
- Respons kegiatan tetap menyertakan `kategori` (nama) di samping
  `kategori_id` agar klien lama tetap berjalan.

## 5. Teknologi yang Digunakan

| Komponen | Teknologi |
|---|---|
| Aplikasi mobile | Flutter, Dart, SQLite (mode lokal) |
| Backend API | FastAPI, SQLAlchemy, Alembic, Pydantic |
| Dashboard admin | Laravel 13, Filament 5, Livewire, FrankenPHP |
| Database | MySQL 8 |
| Orkestrasi | Docker Compose (mysql, api, admin, adminer) |
| Pengujian | `flutter analyze`, `flutter test`, `php artisan test`, uji API, uji E2E |

## 6. Implementasi

### 6.1 Basis data dan migrasi `0003`

Migrasi `0003` menambahkan tabel `kategori` dan kolom `kegiatan.kategori_id`,
lalu memindahkan kategori teks lama ke tabel baru. Migrasi memakai
`UPDATE ... JOIN`, sehingga **MySQL** menjadi database utama; SQLite hanya
dipakai Flutter untuk mode lokal.

Struktur tabel `kategori`:

| Kolom | Tipe | Keterangan |
|---|---|---|
| `id` | int | Primary key, auto increment |
| `nama` | varchar(30) | Unik |
| `urutan` | int | Urutan tampil, default 0 |
| `aktif` | tinyint(1) | Default 1 |
| `created_at`, `updated_at` | datetime | Default `now()` |

Hasil uji migrasi: `alembic upgrade` → `downgrade` → `upgrade` berhasil, dan
revisi aktif tercatat `0003 (head)`.

### 6.2 API kategori dan validasi

- `GET /kategori` hanya mengembalikan kategori aktif, terurut berdasarkan
  `urutan`.
- Pengeluaran **wajib** memiliki `kategori_id`; permintaan tanpa kategori
  ditolak `422`.
- `kategori_id` yang tidak ada atau sudah nonaktif juga ditolak `422`.
- Kategori yang sudah dipakai kegiatan tidak dapat dihapus karena foreign key
  `ON DELETE RESTRICT`; admin menonaktifkannya lewat saklar **Aktif**.
- Laporan harian menambahkan agregat `per_kategori`.

### 6.3 Kategori dinamis di Flutter

- `KategoriApi.daftar()` memanggil `GET /kategori` melalui `CacheClient`,
  sehingga kategori tetap tersedia saat offline.
- `ApiKegiatanRepository` meneruskan panggilan ke API, sedangkan
  `SqliteKegiatanRepository` mengembalikan `kategoriBawaan` (id 1–5) untuk mode
  lokal.
- Form kegiatan membangun chip kategori dari `FutureBuilder<List<Kategori>>`.
- Bila kegiatan lama memakai kategori yang sudah dinonaktifkan, kategori itu
  tetap ditampilkan pada chip agar kegiatan lama masih dapat disimpan ulang.
- `Kegiatan.toJson()` mengirim `kategori_id`; `fromJson()` membaca
  `kategori_id` dan nama `kategori`.

### 6.4 Layanan admin Laravel + Filament

- `docker-compose.yml` menambah service `admin` (FrankenPHP, port 8080) yang
  menunggu MySQL dan API sehat.
- Saat start, `admin/docker/start.sh` menjalankan `migrate`, `db:seed`,
  `filament:upgrade`, lalu server.
- Migrasi bawaan Laravel diubah menjadi tabel `admins` dan
  `admin_password_reset_tokens`.
- `Admin` mengimplementasikan `FilamentUser` dan `canAccessPanel()`
  mengembalikan `true` untuk lingkungan praktikum.

### 6.5 Tiga Resource Filament

| Resource | Isi | Catatan |
|---|---|---|
| **Kategoris** | nama, urutan, aktif, jumlah kegiatan | `reorderable('urutan')`; tombol hapus disembunyikan bila sudah dipakai; aksi massal **Nonaktifkan** |
| **Kegiatans** | tanggal, judul, pengguna, tipe, nominal, kategori, selesai | hanya baca + hapus, infolist detail, tiga filter |
| **Penggunas** | nama, email, target harian, jumlah kegiatan, total pengeluaran, aktif | tanpa tombol tambah; akun dibuat dari mobile |

Panel memakai `brandName('TabungKu Admin')`, warna Teal, `FilamentInfoWidget`
dihapus, dan `APP_LOCALE=id`.

### 6.6 Widget statistik, grafik, dan filter

- `StatistikHariIni` menampilkan empat kartu: pengguna aktif + pendaftar hari
  ini, kegiatan hari ini + jumlah selesai dengan sparkline 7 hari, pemasukan,
  dan pengeluaran dalam Rupiah.
- `PengeluaranPerKategori` adalah grafik donat dengan filter 7/30/365 hari.
- `ArusKas` adalah grafik garis 14 hari; hari tanpa data tetap muncul dengan
  nilai 0 karena tanggal diisi berurutan.
- Filter Kegiatan terdiri dari `SelectFilter` kategori, `SelectFilter` pengguna
  yang dapat dicari, dan `Filter` rentang tanggal dengan indikator
  "Dari …" / "Sampai …".

## 7. Hasil Pengujian

### 7.1 Ringkasan

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | **No issues found** |
| `flutter test` | **38 test lulus** |
| `php artisan test` (Filament) | **9 test lulus, 38 assertion** |
| Migrasi `0003` | upgrade → downgrade → upgrade berhasil di MySQL |
| Uji API kategori | seluruh skenario sesuai harapan |
| Enam skenario Bagian I | seluruhnya berhasil |
| Pengujian ulang salinan `tugas12` | analyze bersih, 38 test Flutter lulus, 9 test Filament lulus (38 assertion) |

### 7.2 `flutter analyze` dan `flutter test`

```text
Analyzing mobile...
No issues found! (ran in 1.0s)
```

`flutter test` menjalankan 38 test dari delapan berkas:

| Berkas test | Cakupan |
|---|---|
| `api_client_test.dart` | Header Authorization, refresh token 401, satu refresh untuk beberapa request |
| `auth_api_test.dart` | Login, simpan/pulihkan sesi, validasi kata sandi |
| `cache_client_test.dart` | Cache GET saat online, mode offline, galat tanpa cache |
| `health_service_test.dart` | Status dan waktu server |
| `kegiatan_api_test.dart` | `toJson`/`fromJson`, filter tanggal, tambah, `setSelesai`, hapus, pesan 422 |
| `laporan_api_test.dart` | Ringkasan, laporan harian, rentang, galat 400 |
| `repository_test.dart` | Alur galat → Coba lagi → data tampil |
| `form_kategori_test.dart` | Chip dari repository, penolakan tanpa kategori, kategori nonaktif tetap terpilih |

Hasil akhir:

```text
00:02 +38: All tests passed!
```

### 7.3 `php artisan test`

```text
PASS  Tests\Unit\ExampleTest
✓ that true is true

PASS  Tests\Feature\DashboardTest
✓ halaman login dan dashboard dapat dibuka
✓ widget statistik dan dua grafik dirender

PASS  Tests\Feature\ExampleTest
✓ halaman utama mengarah ke admin

PASS  Tests\Feature\KegiatanFilterTest
✓ filter kategori dan pengguna
✓ filter rentang tanggal menyaring kegiatan lama

PASS  Tests\Feature\LatihanMandiriTest
✓ kolom total pengeluaran tidak menghitung pemasukan
✓ aksi massal menonaktifkan banyak kategori
✓ pesan validasi required dan unique bahasa indonesia

Tests:    9 passed (38 assertions)
Duration: 1.08s
```

`KegiatanFilterTest` memakai `filterTable()`, `assertCanSeeTableRecords()`, dan
`assertCanNotSeeTableRecords()`. Karena database uji memakai MySQL yang sama
dengan data demo, test mengosongkan tabel kegiatan di dalam transaksi lebih
dulu agar paginasi tabel hanya berisi record buatan test.

`LatihanMandiriTest` menutup tiga celah yang sebelumnya belum diuji:
`assertTableColumnStateSet('pengeluaran_sum_nominal', …)` membuktikan kolom
total hanya menjumlahkan `tipe = pengeluaran`, `callTableBulkAction('nonaktifkan', …)`
membuktikan aksi massal mengubah dua kategori sekaligus, dan `Validator`
memastikan pesan `required`/`unique` tampil dalam Bahasa Indonesia.

### 7.4 Uji API kategori

| Pemeriksaan | Hasil |
|---|---|
| Revisi Alembic | `0003 (head)` |
| `GET /kategori` | `[Belajar, Makan, Transport, Lainnya, Kos]` — kategori nonaktif tidak ikut |
| POST tanpa `kategori_id` | `422 Value error, kategori wajib dipilih untuk pengeluaran` |
| POST `kategori_id` tidak ada | `422 kategori tidak ditemukan atau sudah nonaktif` |
| POST kategori valid | `201`, kegiatan tersimpan dengan `kategori: "Transport"` |
| PATCH `selesai` | `selesai: true`, `kategori` dan `kategori_id` tetap terbaca |
| Laporan harian | 7 kegiatan, 4 selesai; pemasukan 100.000, pengeluaran 379.000, tabungan −279.000 |

Agregat `per_kategori` pada laporan harian:

| Kategori | Total |
|---|---|
| Kos | 300.000 |
| Transport | 64.000 |
| Makan | 15.000 |

### 7.5 Enam skenario ujung ke ujung (Bagian I)

| No | Tindakan admin | Hasil yang diamati |
|---|---|---|
| 1 | Tambah kategori **Kos** urutan 6 | `GET /kategori` berisi Kos; chip Kos muncul di form Flutter |
| 2 | Geser **Belajar** ke posisi pertama | Urutan API menjadi `Belajar, Makan, Transport, Hiburan, Lainnya, Kos` |
| 3 | Nonaktifkan **Hiburan** | Hiburan hilang dari daftar kategori aktif; kegiatan lama "Nonton film" tetap menampilkan Hiburan |
| 4 | Coba hapus **Makan** yang terpakai | Tombol hapus tidak tersedia; Kos yang belum dipakai masih bisa dihapus |
| 5 | Nonaktifkan **Budi** | Login Budi `403 Akun dinonaktifkan oleh admin`; token lama juga `403` |
| 6 | Tambah kegiatan **Bayar kos** dari API/mobile | `201`, kegiatan muncul di tabel Kegiatan dashboard dengan kategori Kos |

Catatan skenario 3 dan 5 sesuai rancangan: data historis tidak hilang, tetapi
akses dan pilihan baru dibatasi.

### 7.6 Pengujian ulang salinan `tugas12`

Salinan proyek untuk pengumpulan Tugas 12 diuji ulang secara terpisah:

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | No issues found (0,7 detik) |
| `flutter test` | 38 test lulus |
| `php artisan test` | 9 test lulus, 38 assertion |

## 8. Latihan Mandiri

Keempat latihan pada modul dikerjakan pada proyek `praktikum` dan disalin ke
`tugas12`. Latihan 1–3 diuji otomatis oleh
`tests/Feature/LatihanMandiriTest.php` (3 test, 12 assertion).

| No | Latihan | Berkas | Hasil |
|---|---|---|---|
| 1 | Pencarian email pada filter Pengguna + total pengeluaran per pengguna | `KegiatanResource.php`, `PenggunaResource.php`, `Pengguna.php` | Filter pengguna mencari `nama` dan `email`; kolom **Total pengeluaran** memakai `->sum('pengeluaran', 'nominal')` |
| 2 | Bulk action menonaktifkan banyak kategori | `KategoriResource.php` | Aksi **Nonaktifkan** pada toolbar tabel, dengan konfirmasi dan `deselectRecordsAfterCompletion()` |
| 3 | Publikasi dan terjemahan pesan validasi | `lang/en/*.php`, `lang/id/validation.php` | `required` → ":attribute wajib diisi." dan `unique` → ":attribute sudah digunakan."; aturan lain memakai fallback Inggris |
| 4 | Alasan `ToggleColumn` lebih tepat daripada tombol hapus pengguna | laporan ini | Dijelaskan pada bagian 8.4 |

### 8.1 Pencarian email dan total pengeluaran

Filter Pengguna pada tabel Kegiatan kini memakai
`->searchable(['nama', 'email'])` (didukung Filament 5) dan label opsi
menampilkan nama beserta email:

```php
SelectFilter::make('user_id')
    ->label('Pengguna')
    ->relationship('pengguna', 'nama')
    ->searchable(['nama', 'email'])
    ->getOptionLabelFromRecordUsing(
        fn (Pengguna $record): string => "{$record->nama} ({$record->email})",
    )
    ->preload(),
```

Agar kolom total hanya menjumlahkan pengeluaran (bukan pemasukan), model
`Pengguna` mendapat relasi terbatas:

```php
public function pengeluaran(): HasMany
{
    return $this->hasMany(Kegiatan::class, 'user_id')
        ->where('tipe', 'pengeluaran');
}
```

Kolom agregat di `PenggunaResource`:

```php
TextColumn::make('pengeluaran_sum_nominal')
    ->sum('pengeluaran', 'nominal')
    ->label('Total pengeluaran')
    ->money('IDR', locale: 'id', decimalPlaces: 0)
    ->placeholder('Rp 0'),
```

### 8.2 Bulk action nonaktifkan kategori

`KategoriResource` menambahkan aksi massal pada `toolbarActions()`:

```php
BulkAction::make('nonaktifkan')
    ->label('Nonaktifkan')
    ->requiresConfirmation()
    ->modalHeading('Nonaktifkan kategori terpilih?')
    ->modalDescription('Kategori nonaktif tidak muncul di aplikasi, tetapi kegiatan lama tetap menyimpan kategorinya.')
    ->action(fn (Collection $records) => $records->each->update(['aktif' => false]))
    ->deselectRecordsAfterCompletion(),
```

Kategori yang dinonaktifkan tetap tersimpan dan kegiatan lama tidak kehilangan
nama kategori; hanya pilihan pada data baru yang hilang.

### 8.3 Publikasi dan terjemahan validasi

Berkas bahasa Laravel dipublikasikan lebih dulu, sesuai perintah pada modul:

```bash
docker compose exec admin php artisan lang:publish
```

Perintah tersebut membuat `lang/en/auth.php`, `lang/en/pagination.php`,
`lang/en/passwords.php`, dan `lang/en/validation.php`. Salinan
`lang/id/validation.php` kemudian diterjemahkan untuk dua pesan yang paling
sering muncul di dashboard:

```php
'required' => ':attribute wajib diisi.',
'unique' => ':attribute sudah digunakan.',
```

Aturan lain sengaja dibiarkan berbahasa Inggris, bukan dihapus. Bila
`lang/id/validation.php` hanya memuat dua kunci tanpa berkas `lang/en`,
Laravel tidak memiliki cadangan terjemahan sehingga dashboard menampilkan
kunci mentah seperti `validation.email`. Dengan `lang/en` hasil
`lang:publish` dan `fallback_locale=en`, pesan yang belum diterjemahkan tetap
terbaca:

```text
required: nama wajib diisi.
unique:   nama sudah digunakan.
email:    The email field must be a valid email address.
```

Daftar `attributes` juga diterjemahkan agar nama kolom pada pesan terbaca
manusiawi, misalnya `target harian` alih-alih `target_harian`. Dengan
`APP_LOCALE=id` pada `docker-compose.yml`, kesalahan seperti nama kategori
kosong atau nama kategori ganda tampil dalam Bahasa Indonesia.

### 8.4 Mengapa `ToggleColumn` lebih tepat daripada hapus pengguna

- **Riwayat tetap utuh.** Menghapus pengguna akan menghapus atau menggantung
  kegiatan miliknya, padahal kegiatan itu dipakai laporan dan grafik dashboard.
  Menonaktifkan hanya mengubah satu kolom sehingga data historis aman.
- **Dapat dibalik.** Saklar dapat dinyalakan kembali tanpa membuat ulang akun;
  penghapusan bersifat permanen.
- **Konsisten dengan aturan basis data.** Kategori memakai `ON DELETE RESTRICT`,
  sedangkan kegiatan pengguna memakai `ON DELETE CASCADE`. Menghapus pengguna
  berpotensi menghapus seluruh kegiatannya, sedangkan menonaktifkan tidak.
- **Aman dari salah klik.** `ToggleColumn` langsung mengubah status dan mudah
  dipulihkan; tombol hapus membutuhkan konfirmasi dan tetap berisiko.
- **Sesuai kebutuhan admin.** Admin hanya perlu mencabut akses, bukan
  menghilangkan identitas pengguna dari laporan.

> Latihan Mandiri 1–3 diuji otomatis oleh `tests/Feature/LatihanMandiriTest.php`
> (3 test, 12 assertion): kolom total hanya menjumlahkan pengeluaran, aksi
> massal menonaktifkan dua kategori, dan kedua pesan validasi tampil dalam
> Bahasa Indonesia. Hasil lengkap ada pada bagian 7.3.

## 9. Pembahasan

1. **Satu sumber data.** Kategori yang diubah admin langsung terbaca oleh
   aplikasi Flutter melalui API tanpa membangun ulang aplikasi. Ini menghapus
   kelemahan daftar kategori statis pada pertemuan sebelumnya.
2. **Pemisahan tanggung jawab migrasi.** Alembic tetap menjadi pemilik skema
   domain, sedangkan Laravel hanya mengelola tabel autentikasi admin. Pola ini
   mencegah dua sistem migrasi saling menimpa.
3. **Keamanan data historis.** Kategori dan pengguna tidak dihapus permanen,
   melainkan dinonaktifkan. Foreign key `ON DELETE RESTRICT` menjaga kegiatan
   lama tetap valid, dan pengecekan kolom `aktif` pada setiap request menutup
   akses pengguna nonaktif meskipun token lama masih beredar.
4. **Kualitas kode.** `flutter analyze` bersih dan 38 test Flutter menutup
   alur API, cache, autentikasi, repository, serta form kategori. Sisi admin
   ditutup 6 feature test untuk dashboard dan filter tabel.
5. **Konsistensi tampilan.** Dashboard, widget statistik, dua grafik, dan filter
   memakai data yang sama dengan aplikasi mobile, sehingga laporan admin dan
   laporan pengguna tidak berbeda.

## 10. Pertanyaan Refleksi

### 10.1 Apa yang terjadi bila Laravel juga memiliki migrasi untuk tabel kegiatan?

Akan ada dua pemilik skema. Saat `admin/docker/start.sh` menjalankan
`php artisan migrate`, Laravel dapat gagal karena tabel `kegiatan` sudah dibuat
Alembic (`SQLSTATE[42S01] Table 'kegiatan' already exists`), atau bila
migrasinya mengubah kolom, definisi tabel dapat berbeda dengan yang diharapkan
SQLAlchemy. Rollback Laravel juga berisiko menghapus data domain. Karena itu
tabel domain tetap dimiliki Alembic dan Laravel hanya memetakannya melalui
`#[Table(...)]`; migrasi Laravel dibatasi pada `admins`, `sessions`, `cache`,
dan `jobs`.

### 10.2 Mengapa hapus kategori diganti menonaktifkan? Apa peran `ON DELETE RESTRICT`?

Kategori yang sudah dipakai tidak boleh hilang karena kegiatan lama dan laporan
per kategori membutuhkan namanya. `ON DELETE RESTRICT` menolak penghapusan di
tingkat database selama masih ada baris `kegiatan.kategori_id` yang merujuk ke
kategori tersebut. Admin cukup mematikan saklar **Aktif**: kategori hilang dari
pilihan data baru, tetapi data lama tetap valid. Tindakan ini juga dapat
dibatalkan.

### 10.3 Jelaskan masalah N+1 query dan cara mengatasinya.

N+1 terjadi ketika satu query mengambil daftar kegiatan, lalu setiap baris
memicu satu query tambahan untuk mengambil kategorinya. Untuk 50 kegiatan,
muncul 1 + 50 query. Solusinya eager loading: `backend/app/routers/kegiatan.py`
memakai `.options(joinedload(Kegiatan.kategori))` pada daftar dan detail
kegiatan, sehingga kategori diambil dalam query yang sama. Di sisi Eloquent,
relasi `kegiatan()`/`kategori()` dipakai bersama `with()` atau kolom relasi
seperti `TextColumn::make('kategori.nama')`, sehingga Filament memuat relasi
secara batch, bukan per baris.

### 10.4 Admin menonaktifkan akun, tetapi pengguna masih memegang access token 15 menit. Apakah masih bisa mengakses data?

Tidak. Setiap request dengan `UserAktif` memanggil `get_current_user` di
`backend/app/deps.py` yang membaca ulang pengguna dari database:

```python
user = db.get(User, user_id)
if user is None:
    raise gagal
if not user.aktif:
    raise HTTPException(
        status.HTTP_403_FORBIDDEN, "Akun dinonaktifkan oleh admin"
    )
```

Jadi token yang belum kedaluwarsa tetap ditolak `403`. Login
(`app/routers/auth.py` baris 58) dan refresh token (baris 106) juga memeriksa
`user.aktif`, sehingga pengguna tidak bisa memperpanjang sesi.

### 10.5 Bandingkan usaha membuat CRUD kategori di Filament dengan di Flutter.

Di Filament, satu Resource cukup mendeklarasikan form, kolom tabel, dan aksi;
login, sesi, pagination, pencarian, validasi, konfirmasi, filter, serta
tampilan responsif sudah disediakan panel. CRUD kategori di proyek ini selesai
dalam satu berkas ±80 baris. Di Flutter, hal yang sama menuntut layar daftar,
layar form, state management, pemanggilan API, penanganan loading/galat,
validasi, cache offline, dan rilis ulang aplikasi setiap ada perubahan.
Karena itu Filament cocok untuk admin di browser, sedangkan Flutter tetap
menjadi aplikasi pengguna akhir.

## 11. Kendala dan Solusi

| Kendala | Solusi |
|---|---|
| Tabel domain sudah ada dan dimiliki Alembic | Laravel tidak membuat migrasi untuk tabel tersebut; model memakai `#[Table(...)]` |
| Test Filament bercampur dengan data demo di MySQL | Tabel kegiatan dikosongkan di dalam transaksi test sebelum assertion |
| Kategori nonaktif masih dipakai kegiatan lama | Kategori nonaktif tetap disertakan pada chip saat mengubah kegiatan lama |
| Grafik garis kehilangan hari tanpa transaksi | Tanggal 14 hari diisi berurutan dengan nilai 0 |
| Aset Filament dan `vendor` tidak disertakan | Dibuat ulang oleh image Docker melalui `composer install` dan `filament:upgrade` |

## 12. Kesimpulan

Praktikum Pertemuan 12 berhasil dilaksanakan. Kategori pengeluaran kini
dikelola melalui dashboard admin Laravel + Filament dan dikonsumsi aplikasi
Flutter secara dinamis. Seluruh Bagian A–I, Tugas, dan Latihan Mandiri selesai.
Hasil pengujian utama: `flutter analyze` tanpa masalah, 38 test Flutter lulus,
9 test Filament lulus (38 assertion), migrasi `0003` berhasil naik-turun, dan
enam skenario ujung ke ujung berjalan sesuai harapan. Salinan `tugas12` juga
lulus pengujian yang sama, dan pertanyaan refleksi telah dijawab pada
bagian 10.

## 13. Lampiran

### 13.1 Akun demo

| Akun | Kata sandi | Dipakai untuk |
|---|---|---|
| `admin@tabungku.test` | `admin12345` | Login dashboard `/admin` |
| `ani@contoh.id` | `rahasia123` | Pengguna mobile |
| `budi@contoh.id` | `rahasia123` | Pengguna mobile (dinonaktifkan pada skenario 5) |
| `citra@contoh.id` | `rahasia123` | Pengguna mobile |

### 13.2 Cara menjalankan

```bash
cd ../praktikum/tabungku-cloud
cp .env.example .env          # jika belum ada
docker compose up -d --build  # mysql, api, admin, adminer

# isi data contoh: 3 akun + kegiatan 30 hari
docker compose exec api python -m scripts.seed_demo
```

- Dashboard: <http://localhost:8080/admin>
- API: <http://localhost:8000/docs>
- Adminer: <http://localhost:8081>

Flutter:

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run                                # mode API
flutter run --dart-define=MODE_DATA=lokal  # mode SQLite lokal
```

### 13.3 Mengulang pengujian

```bash
cd ../praktikum/tabungku-cloud/mobile
flutter analyze
flutter test

cd ../admin
php artisan test
```

Untuk mengulang data contoh:

```bash
cd ..                       # folder tabungku-cloud
docker compose exec api python -m scripts.seed_demo
```

### 13.4 Struktur folder

```text
pertemuan-12/
  README.md                       ringkasan pertemuan
  docs/README.md                  laporan ini
  praktikum/
    tabungku-cloud/
      backend/                    FastAPI + SQLAlchemy + Alembic
      mobile/                     Flutter
      admin/                      Laravel 13 + Filament 5
      docker-compose.yml          mysql, api, admin, adminer
      .env.example
  tugas12/                        salinan proyek untuk Tugas 12
```
