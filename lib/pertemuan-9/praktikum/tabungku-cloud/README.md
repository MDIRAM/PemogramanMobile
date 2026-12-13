# TabungKu Cloud — Pertemuan 9

Pertemuan 9 menambahkan REST API CRUD kegiatan, migrasi Alembic, validasi
Pydantic, endpoint laporan, dan lapisan layanan API di Flutter ke proyek
TabungKu Cloud dari Pertemuan 8.

## Struktur folder

```text
tabungku-cloud/
  docker-compose.yml          mysql, api, adminer
  backend/
    Dockerfile
    start.sh                  alembic upgrade head lalu uvicorn
    requirements.txt
    alembic.ini
    alembic/
      env.py
      script.py.mako
      versions/
        0001_buat_tabel_kegiatan.py
    app/
      config.py
      database.py             engine, SessionLocal, Base, get_db
      models.py               Tipe, Kegiatan
      schemas.py              KegiatanInput, KegiatanPatch, KegiatanOut, laporan
      main.py
      routers/
        health.py
        kegiatan.py
        laporan.py
  mobile/
    lib/
      config/api_config.dart  apiUrl (ValueNotifier) + batasWaktu
      main.dart               model Kegiatan/Ringkasan + UI SQLite Pertemuan 7
      services/
        api_exception.dart
        kegiatan_api.dart
        laporan_api.dart
        health_service.dart
    test/
      kegiatan_api_test.dart
      laporan_api_test.dart
      health_service_test.dart
```

## Menjalankan backend

```bash
cd backend
# dari laptop, tanpa Docker (MySQL lokal di port 3307):
alembic upgrade head
uvicorn app.main:app --reload
```

Dengan Docker Compose:

```bash
cp .env.example .env
docker compose up -d --build
docker compose logs api | grep alembic   # Running upgrade -> 0001
docker compose exec api alembic current  # 0001 (head)
docker compose exec api alembic check    # No new upgrade operations detected.
```

Layanan yang tersedia:

| Layanan | Alamat |
|---|---|
| Swagger UI | http://localhost:8000/docs |
| Health | http://localhost:8000/health |
| Adminer | http://localhost:8081 (Server: `mysql`) |
| MySQL dari laptop | `localhost:3307` |

`start.sh` menjalankan `alembic upgrade head` setiap container API menyala,
sehingga skema database selalu mengikuti revisi terbaru.

## Endpoint

| Method | URL | Keterangan |
|---|---|---|
| GET | `/health` | Status server dan waktu server |
| GET | `/kegiatan` | Daftar kegiatan; filter `tanggal`, `tipe`, `selesai`, `q`; urut `terbaru`/`terlama`; `limit`, `offset`; header `X-Total-Count` |
| GET | `/kegiatan/{id}` | Detail kegiatan, 404 bila tidak ada |
| POST | `/kegiatan` | Membuat kegiatan, 201 Created |
| PUT | `/kegiatan/{id}` | Mengganti seluruh data |
| PATCH | `/kegiatan/{id}` | Mengubah sebagian data, divalidasi ulang |
| DELETE | `/kegiatan/{id}` | Menghapus, 204 No Content |
| GET | `/laporan/harian?tanggal=YYYY-MM-DD` | Ringkasan satu hari + `per_kategori` |
| GET | `/laporan/rentang?mulai=...&sampai=...` | Ringkasan setiap hari (maksimal 31 hari) |

Contoh ringkasan harian:

```json
{
  "tanggal": "2026-10-07",
  "jumlah_kegiatan": 4,
  "selesai": 2,
  "pemasukan": 50000,
  "pengeluaran": 25000,
  "tabungan": 25000,
  "per_kategori": [
    {"kategori": "Makan", "total": 15000},
    {"kategori": "Transport", "total": 10000}
  ]
}
```

Agregat dihitung di SQL memakai `COUNT`, `SUM(CASE WHEN ...)`, `COALESCE`,
dan `GROUP BY`. Endpoint rentang menolak tanggal terbalik atau rentang lebih
dari 31 hari dengan kode 400.

## Hasil uji Bagian F

Pengujian dijalankan terhadap aplikasi FastAPI yang sama memakai database
SQLite sementara (skenario identik dengan Swagger UI):

| No | Permintaan | Hasil |
|---|---|---|
| 1 | POST pengeluaran Rp 15.000 kategori Makan | 201; respons berisi `id` dan `created_at` |
| 2 | POST pemasukan dengan kategori Makan | 201; kategori otomatis `"-"` |
| 3 | POST `judul: " "` | 422 `judul wajib diisi` |
| 4 | POST pengeluaran kategori `"Jajan"` | 422 dengan daftar kategori yang sah |
| 5 | PATCH `/kegiatan/1` `{"selesai": true}` | 200; `selesai` dan `updated_at` berubah |
| 6 | PATCH `/kegiatan/1` `{"nominal": 0}` | 422; data tidak berubah |
| 7 | GET `/kegiatan?tanggal=2026-10-06&limit=1` | 200; satu data, `x-total-count: 2` |
| 8 | DELETE `/kegiatan/2`, lalu GET `/kegiatan/2` | 204, lalu 404 `Kegiatan tidak ditemukan` |

Skenario laporan "Contoh Skenario Satu Hari" juga sesuai: 4 kegiatan,
2 selesai, pemasukan 50.000, pengeluaran 25.000 (Makan 15.000, Transport
10.000), tabungan 25.000.

## Latihan mandiri

1. **Filter selesai** — `GET /kegiatan?selesai=true` atau `selesai=false`.
2. **Parameter urut** — `GET /kegiatan?urut=terbaru` (default) atau
   `urut=terlama`.
3. **Revisi 0001b kolom catatan** — sudah dicoba dengan
   `alembic revision --autogenerate --rev-id 0001b -m "tambah kolom catatan"`.
   Alembic mendeteksi `Detected added column 'kegiatan.catatan'`, lalu
   `alembic upgrade head` menaikkan revisi ke `0001b`. Setelah
   `alembic downgrade -1`, revisi kembali ke `0001` dan kolom `catatan`
   hilang dari tabel. Berkas revisi dan field `catatan` sudah dihapus lagi
   dari kode akhir agar siap untuk Pertemuan 10.
4. **Tanggal `"06-10-2026"`** — Pydantic membaca field `tanggal` sebagai
   `date` sehingga format harus `YYYY-MM-DD`. Responsnya 422 dengan pesan
   seperti `Input should be a valid date or datetime, invalid character in
   year` pada `detail[0].loc = ["body", "tanggal"]`. Perbaiki menjadi
   `"2026-10-06"`.

## Flutter

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
```

Hasil di lingkungan pengembangan: `flutter analyze` tanpa masalah dan
12 unit test lulus. Unit test memakai `MockClient`, jadi tidak membutuhkan
server berjalan.

`KegiatanApi` menerima `http.Client` lewat konstruktor, sehingga dapat diuji
tanpa server. `apiUrl` berupa `ValueNotifier<String>` agar alamat API dapat
diubah saat aplikasi berjalan; alamat bawaan `http://10.0.2.2:8000` cocok
untuk emulator Android. Untuk perangkat lain gunakan:

```bash
flutter run --dart-define=API_URL=http://localhost:8000
flutter run --dart-define=API_URL=http://IP-LAPTOP:8000
```
