# Pertemuan 12 — Dashboard Admin dengan Laravel dan Filament

Pertemuan 12 menambahkan **dashboard admin** ke TabungKu. Kategori pengeluaran
tidak lagi berupa daftar tetap di kode Flutter, tetapi data yang dikelola
admin. Satu database MySQL dipakai bersama oleh aplikasi Flutter (lewat
FastAPI) dan dashboard Laravel + Filament.

Ada dua salinan proyek pada pertemuan ini:

- [`praktikum/tabungku-cloud`](praktikum/tabungku-cloud) — proyek praktikum
  Bagian A–I beserta seluruh Tugas.
- [`tugas12`](tugas12) — salinan proyek untuk pengumpulan Tugas 12.

Laporan hasil lengkap, termasuk rangkuman seluruh pengujian, ada di
[`docs/README.md`](docs/README.md).

## Cakupan yang dikerjakan

- **Bagian A–B** — tabel `kategori`, migrasi Alembic `0003` beserta migrasi
  data teks → `kategori_id`, endpoint `GET /kategori`, validasi kategori pada
  POST/PUT/PATCH kegiatan, dan laporan per kategori.
- **Bagian C** — kategori dinamis di Flutter: `Kategori`, `KategoriApi`,
  `daftarKategori()` pada repository, chip dari `FutureBuilder`, serta kategori
  lama yang sudah dinonaktifkan tetap dapat dipilih saat mengubah kegiatan.
- **Bagian D–H** — layanan `admin` di Docker Compose, Laravel 13 + Filament 5,
  login pada tabel `admins`, model Eloquent untuk tabel milik Alembic, tiga
  Resource (Kategori, Kegiatan, Pengguna), dan branding **TabungKu Admin**
  dengan warna Teal.
- **Bagian I** — enam skenario ujung ke ujung dijalankan dan didokumentasikan:
  tambah kategori, urutkan kategori, nonaktifkan kategori, larangan hapus
  kategori terpakai, nonaktifkan pengguna, dan kegiatan baru muncul di
  dashboard.
- **Tugas** — `StatsOverviewWidget`, grafik donat 7/30/365 hari, grafik garis
  arus kas 14 hari, filter Kegiatan (kategori, pengguna, rentang tanggal), dan
  feature test Livewire.
- **Latihan Mandiri** — pencarian email pada filter Pengguna, total pengeluaran
  per pengguna, aksi massal menonaktifkan kategori, dan terjemahan pesan
  validasi `required`/`unique` ke Bahasa Indonesia.

## Struktur folder

```text
pertemuan-12/
  README.md                                 ringkasan pertemuan
  docs/
    README.md                               laporan hasil dan pengujian
  praktikum/
    tabungku-cloud/
      backend/                              FastAPI + SQLAlchemy + Alembic
      mobile/                               Flutter
      admin/                                Laravel 13 + Filament 5
      docker-compose.yml                    mysql, api, admin, adminer
      .env.example
  tugas12/                                  salinan proyek untuk Tugas 12
```

## Arsitektur singkat

Laravel **tidak** membuat migrasi untuk tabel `users`, `kategori`, atau
`kegiatan`. Tabel tersebut dimiliki Alembic/FastAPI. Laravel hanya membuat
tabel miliknya sendiri: `admins`, `sessions`, `cache`, dan `jobs`. Model
Eloquent memakai atribut `#[Table(...)]` dan `#[Fillable(...)]` untuk memetakan
tabel yang sudah ada.

## Menjalankan

```bash
cd lib/pertemuan-12/praktikum/tabungku-cloud
cp .env.example .env          # jika belum ada
docker compose up -d --build  # mysql, api, admin, adminer

# isi data contoh: 3 akun + kegiatan 30 hari
docker compose exec api python -m scripts.seed_demo
```

Dashboard: <http://localhost:8080/admin>

| Akun | Kata sandi | Keterangan |
|---|---|---|
| `admin@tabungku.test` | `admin12345` | Admin Filament |
| `ani@contoh.id` | `rahasia123` | Pengguna mobile |
| `budi@contoh.id` | `rahasia123` | Pengguna mobile |
| `citra@contoh.id` | `rahasia123` | Pengguna mobile |

API: <http://localhost:8000/docs> · Adminer: <http://localhost:8081>

Flutter:

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run                              # mode API
flutter run --dart-define=MODE_DATA=lokal # mode SQLite lokal
```

## Hasil pengujian

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test` | 38 test lulus |
| `php artisan test` (Filament) | 9 test lulus, 38 assertion |
| Migrasi `0003` | upgrade → downgrade → upgrade berhasil di MySQL |
| Enam skenario Bagian I | seluruhnya berhasil |

Rincian keluaran setiap pengujian, termasuk pengujian ulang salinan
`tugas12`, dicatat pada laporan di [`docs/README.md`](docs/README.md).

## Dokumentasi dan laporan

- Laporan hasil dan pengujian: [`docs/README.md`](docs/README.md)
- Dokumentasi teknis proyek:
  [`praktikum/tabungku-cloud/README.md`](praktikum/tabungku-cloud/README.md)

## Catatan penting

- Migrasi `0003` memakai `UPDATE ... JOIN`, sehingga **MySQL** adalah database
  utama. SQLite hanya dipakai aplikasi Flutter untuk mode lokal, bukan untuk
  migrasi backend.
- Kategori yang sudah dipakai kegiatan tidak dapat dihapus karena foreign key
  `ON DELETE RESTRICT`; admin menonaktifkannya lewat saklar **Aktif**.
- Pengguna yang dinonaktifkan tidak dapat login dan request dengan access token
  lama tetap ditolak `403` karena setiap request memeriksa kolom `aktif`.
- `admin/vendor`, aset Filament hasil publikasi, dan `admin/.env` tidak
  disertakan dalam repositori; semuanya dibuat ulang oleh image Docker
  (`composer install`, `php artisan filament:upgrade`).
