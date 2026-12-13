# Pertemuan 11 — Integrasi Flutter dengan API (Repository Pattern)

Pertemuan 11 memindahkan akses data Flutter ke **repository pattern**.
Halaman tidak lagi memanggil `DbHelper` atau layanan HTTP secara langsung;
halaman hanya mengenal kontrak `KegiatanRepository`. Sumber data dapat ditukar
antara FastAPI dan SQLite tanpa mengubah UI, dan widget dapat diuji memakai
repository palsu tanpa server maupun database.

Ada dua salinan proyek pada pertemuan ini:

- [`praktikum/tabungku-cloud`](praktikum/tabungku-cloud) — proyek praktikum
  Bagian A–F beserta Tugas (a) dan (b).
- [`tugas11`](tugas11) — salinan proyek untuk pengerjaan Tugas 11 (a dan b).

Keduanya memakai satu folder dokumentasi bersama, yaitu [`docs`](docs).

## Cakupan yang dikerjakan

- **Bagian A–B** — kontrak `KegiatanRepository` beserta dua implementasi:
  `ApiKegiatanRepository` (FastAPI) dan `SqliteKegiatanRepository` (SQLite
  Pertemuan 7). Sumber data dipilih lewat
  `--dart-define=MODE_DATA=lokal`.
- **Bagian C** — `GalatView` yang membedakan galat server (`ApiException`)
  dan galat jaringan, lengkap dengan tombol **Coba lagi**.
- **Bagian D–E** — halaman Hari Ini, Laporan, dan Form memakai repository;
  request paralel dengan `Future.wait`, pull-to-refresh, indikator simpan,
  dan form yang tetap terbuka bila penyimpanan gagal.
- **Bagian F** — widget test dengan `FakeRepository` tanpa server/database.
- **Tugas (a)** — target harian disimpan di akun melalui
  `PATCH /users/me`; slider Pengaturan menyimpan ke server.
- **Tugas (b)** — cache network-first (`CacheClient` + `CacheStore`),
  banner offline, dan enam unit test cache.

## Struktur folder

```text
pertemuan-11/
  README.md                           dokumentasi utama pertemuan
  Laporan Praktikum Pertemuan 11.pdf  laporan bergambar (33 halaman)
  docs/                               satu-satunya folder dokumentasi
    README.md                         indeks gambar dan bukti
    00-arsitektur-repository.png
    01-beranda-hari-ini.png
    02-halaman-laporan.png
    03-form-kegiatan.png
    04-pengaturan-target.png
    05-banner-offline.png
    06-galat-coba-lagi.png
    07-hasil-analyze-test.png
    08-hasil-tes-backend.png
    hasil-analyze.txt
    hasil-tes-flutter.txt
    hasil-tes-backend.txt
    tugas11-hasil-analyze.txt
    tugas11-hasil-tes-flutter.txt
    tugas11-hasil-tes-backend.txt
    bukti-isolasi-data.sh
    bukti-isolasi-data.txt
    bukti-isolasi-data-docker.txt
  praktikum/
    tabungku-cloud/
      backend/                        FastAPI + SQLAlchemy + Alembic
      mobile/                         Flutter
      .env.example
      docker-compose.yml
  tugas11/
    backend/                          Tugas (a): UserUpdate + PATCH /users/me
    mobile/                           Tugas (a) dan (b) di Flutter
    .env.example
    docker-compose.yml
```

## Dokumentasi dan hasil

Semua penjelasan, gambar, dan bukti pengujian berada di README ini dan
[`docs/README.md`](docs/README.md). Beberapa gambar utama:

| Gambar | Keterangan |
|---|---|
| `docs/00-arsitektur-repository.png` | Arsitektur repository. |
| `docs/01-beranda-hari-ini.png` | Halaman Hari Ini. |
| `docs/02-halaman-laporan.png` | Halaman Laporan. |
| `docs/05-banner-offline.png` | Banner mode offline. |
| `docs/07-hasil-analyze-test.png` | Analyze dan 35 test Flutter. |
| `docs/08-hasil-tes-backend.png` | 23 pemeriksaan backend. |

Gambar 01–06 dihasilkan dari render widget nyata dengan repository palsu dan
data contoh. Laporan PDF memuat seluruh gambar beserta pembahasan.

## Menjalankan

Backend (SQLite untuk pengujian cepat):

```bash
cd praktikum/tabungku-cloud/backend
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
export DATABASE_URL=sqlite:////tmp/tabungku11.db
export JWT_SECRET=kunci-uji-yang-panjang
alembic upgrade head
uvicorn app.main:app --reload
```

Flutter:

```bash
cd praktikum/tabungku-cloud/mobile
flutter pub get
flutter analyze
flutter test

# API (bawaan)
flutter run

# Kembali ke SQLite Pertemuan 7 tanpa mengubah kode halaman
flutter run --dart-define=MODE_DATA=lokal

# Alamat API untuk HP fisik
flutter run --dart-define=API_URL=http://192.168.1.10:8000
```

Proyek `tugas11` dijalankan dengan perintah yang sama dari folder
`tugas11/mobile` dan `tugas11/backend`.

## Hasil pengujian

| Pemeriksaan | Praktikum | Tugas 11 |
|---|---|---|
| `flutter analyze` | No issues found | No issues found |
| `flutter test` | 35 test lulus | 35 test lulus |
| Uji backend Tugas (a) | 23 pemeriksaan lulus | 23 pemeriksaan lulus |

Bukti teks lengkap ada di [`docs`](docs). Laporan lengkap dengan gambar hasil
tersedia di [`Laporan Praktikum Pertemuan 11.pdf`](<Laporan Praktikum Pertemuan 11.pdf>).

## Catatan Tugas 11

- **Tugas (a)** — `UserUpdate` menerima `nama` dan `target_harian` opsional
  dengan rentang 0–10.000.000. `PATCH /users/me` hanya mengubah field yang
  dikirim. Di Flutter, `AuthApi.ubahTarget()` memanggil endpoint tersebut,
  lalu slider Pengaturan menyimpan ke server dan mengembalikan nilai bila
  gagal.
- **Tugas (b)** — `CacheClient` menyimpan respons GET 200 per
  `id pengguna|URL`. Saat jaringan gagal, isi cache dikembalikan sebagai
  respons 200 dan banner offline menampilkan waktu terakhir pembaruan.
  Cache dihapus saat logout. Enam unit test mencakup online, offline,
  tanpa cache, non-GET, isolasi akun, dan logout.

Rincian implementasi dan cuplikan kode ada di
[`praktikum/tabungku-cloud/README.md`](praktikum/tabungku-cloud/README.md)
dan [`tugas11/README.md`](tugas11/README.md).
