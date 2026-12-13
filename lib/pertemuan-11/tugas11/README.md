# TabungKu Cloud — Tugas 11

Folder ini adalah salinan proyek praktikum Pertemuan 11 untuk pengerjaan
**Tugas 11 (a dan b)**. Proyek asli tetap berada di
[`../praktikum/tabungku-cloud`](../praktikum/tabungku-cloud) dan tidak diubah.

Pertemuan 11 memindahkan akses data Flutter ke **repository pattern**.
Halaman tidak lagi memanggil `DbHelper` atau `KegiatanApi` secara langsung;
halaman hanya mengenal kontrak `KegiatanRepository`. Dengan begitu sumber data
dapat ditukar antara FastAPI dan SQLite tanpa mengubah UI, dan widget dapat
diuji memakai repository palsu tanpa server maupun database.

Selain Bagian A–F, dua tugas juga dikerjakan:

- **Tugas (a)** — target harian disimpan di akun melalui `PATCH /users/me`.
- **Tugas (b)** — cache **network first** dengan banner offline.

## Struktur folder

```text
tabungku-cloud/
  docker-compose.yml                 mysql, api, adminer + JWT_SECRET
  .env.example
  backend/
    alembic/versions/
      0001_buat_tabel_kegiatan.py
      0002_users_dan_pemilik_kegiatan.py
    app/
      config.py                      jwt_secret, algoritma, umur token
      models.py                      User.target_harian, Kegiatan(user_id)
      schemas.py                     UserUpdate, KegiatanInput, ...
      security.py                    Argon2 + JWT access/refresh
      deps.py                        get_current_user, DbSession, UserAktif
      main.py
      routers/
        auth.py                      register, login, me, PATCH me, refresh
        kegiatan.py                  CRUD terfilter user_id
        laporan.py                   laporan terfilter user_id
  mobile/
    lib/
      config/api_config.dart         apiUrl, batasWaktu, modeData
      data/
        db_helper.dart               SQLite Pertemuan 7
        kegiatan_repository.dart     kontrak + implementasi API/SQLite
        cache_store.dart             SqliteCacheStore + MemoryCacheStore
      models/kegiatan.dart
      models/pengguna.dart
      services/
        api_client.dart              Authorization + auto refresh
        cache_client.dart            network-first CacheClient
        auth_api.dart                termasuk ubahTarget()
        kegiatan_api.dart            client bawaan CacheClient
        laporan_api.dart             client bawaan CacheClient
        token_storage.dart
      state/sesi.dart                profil, token, hapusSesi + hapus cache
      pages/
        beranda_page.dart            Hari Ini: Future.wait, refresh, galat
        laporan_page.dart            harian + rentang paralel
        form_kegiatan_page.dart      indikator simpan, form tidak tertutup
        pengaturan_page.dart         slider target ke server
        shell_page.dart              banner offline + navigasi
      widgets/
        galat_view.dart              galat server/jaringan + Coba lagi
        kegiatan_tile.dart
        ringkasan_card.dart
      utils/format.dart
      main.dart
    test/
      repository_test.dart           FakeRepository + widget test
      cache_client_test.dart         enam skenario cache
      auth_api_test.dart
      api_client_test.dart
      kegiatan_api_test.dart
      laporan_api_test.dart
      health_service_test.dart
```

Dokumentasi gambar dan bukti teks berada di satu folder bersama:
[`../docs`](../docs). Salinan proyek praktikum ada di
[`../praktikum/tabungku-cloud`](../praktikum/tabungku-cloud).

## Bagian A–B: kontrak dan dua implementasi

`lib/data/kegiatan_repository.dart` memuat `versiData` (dipindahkan dari
`DbHelper`), kelas abstrak `KegiatanRepository`, serta variabel global `repo`
yang dipilih saat aplikasi dijalankan:

```dart
KegiatanRepository repo = modeData == 'lokal'
    ? SqliteKegiatanRepository()
    : ApiKegiatanRepository();
```

`ApiKegiatanRepository` membungkus `KegiatanApi` dan `LaporanApi`.
`SqliteKegiatanRepository` membungkus `DbHelper`; laporan harian menggabungkan
`ringkasan` dan `pengeluaranPerKategori`, sedangkan rentang dihitung per hari
karena SQLite tidak punya endpoint rentang. Setiap operasi tulis baru
menaikkan `versiData` **setelah request berhasil**.

Pilihan sumber data:

```bash
flutter run                              # API (bawaan)
flutter run --dart-define=MODE_DATA=lokal # SQLite Pertemuan 7
```

## Bagian C: penanganan galat

`GalatView` menampilkan pesan dari `ApiException` bila galat berasal dari
server, dan pesan umum bila jaringan tidak dapat dihubungi:

- ikon `error_outline` untuk galat server, `cloud_off` untuk galat jaringan;
- tombol **Coba lagi** memanggil ulang loader halaman;
- `tampilkanGalat()` menampilkan pesan singkat lewat `SnackBar` untuk operasi
  tulis (centang, hapus, simpan form, simpan target).

## Bagian D–E: halaman

**Hari Ini** mengirim dua request sekaligus:

```dart
final hasil = await Future.wait<Object>([
  repo.pada(tanggal),
  repo.ringkasan(tanggal),
]);
```

Daftar dibungkus `RefreshIndicator` dengan
`AlwaysScrollableScrollPhysics`, sehingga pull-to-refresh tetap bekerja saat
daftar kosong. Centang memakai `repo.setSelesai()` (PATCH satu field), bukan
`ubah()` yang mengirim seluruh data.

**Laporan** mengambil laporan harian dan rentang tujuh hari secara paralel.
Di SQLite ini berarti 9 query; di API cukup 2 request. Tanggal dapat diganti
lewat date picker.

**Form** memakai `bool _menyimpan`: tombol menampilkan spinner, tidak dapat
ditekan dua kali, dan form tidak ditutup bila penyimpanan gagal. Isian
pengguna tetap ada untuk dicoba lagi.

## Bagian F: widget test dengan repository palsu

`test/repository_test.dart` berisi `FakeRepository` yang mengimplementasikan
seluruh kontrak. Test yang dijalankan:

1. galat → tombol **Coba lagi** → data tampil;
2. daftar dari repository tampil di `KegiatanTile`;
3. hapus memicu halaman memuat ulang (`jumlahPanggil` bertambah);
4. `ApiKegiatanRepository.tambah` menaikkan `versiData` (MockClient).

Karena `repo` adalah variabel global yang dapat diganti, test tidak
membutuhkan server, MySQL, maupun SQLite.

## Tugas (a): target harian di server

Backend menambah skema dan endpoint:

```python
class UserUpdate(BaseModel):
    nama: str | None = Field(default=None, min_length=1, max_length=100)
    target_harian: int | None = Field(default=None, ge=0, le=10_000_000)


@router.patch("/users/me", response_model=UserOut)
def ubah_profil(data: UserUpdate, db: DbSession, user: UserAktif):
    perubahan = data.model_dump(exclude_unset=True)
    for kolom, nilai in perubahan.items():
        setattr(user, kolom, nilai)
    db.commit()
    db.refresh(user)
    return user
```

`PATCH` hanya mengubah field yang dikirim. `target_harian` dibatasi
0–10.000.000; `nama` spasi saja ditolak 422.

Di Flutter, `AuthApi.ubahTarget()` memanggil endpoint tersebut dengan
`ApiClient` (agar header Authorization dan refresh token ikut), lalu
`perbaruiProfil()` memperbarui profil tersimpan. Halaman Pengaturan memakai
slider 0–500.000 dengan langkah 5.000. Bila penyimpanan gagal, nilai slider
dikembalikan ke nilai server dan `SnackBar` ditampilkan. Batas 10.000.000
tetap berlaku di API; batas slider hanya untuk kenyamanan UI dan dapat diubah
lewat `_maksTarget`.

## Tugas (b): mode offline network first

`lib/data/cache_store.dart` menyediakan:

- `SqliteCacheStore` — berkas `tabungku_cache.db`, tabel
  `cache(kunci TEXT PRIMARY KEY, isi TEXT, waktu TEXT)`;
- `MemoryCacheStore` — versi test tanpa SQLite.

`lib/services/cache_client.dart` membungkus `ApiClient`:

1. Hanya request **GET** yang di-cache.
2. Respons 200 disimpan bersama waktu sekarang; `statusOffline` dikosongkan.
3. Bila jaringan gagal/timeout (10 detik), isi cache dikembalikan sebagai
   respons 200 dan `statusOffline` diisi waktu penyimpanan.
4. Bila tidak ada cache, galat asli dilempar kembali.
5. Kunci cache adalah `id pengguna|URL`, sehingga data dua akun di satu HP
   tidak tertukar.
6. `hapusSesi()` menghapus token **dan** seluruh cache.

`ShellPage` menampilkan banner di atas seluruh halaman:

> Offline: menampilkan data tersimpan (terakhir diperbarui pukul HH:mm).

Banner dapat ditutup. `KegiatanApi` dan `LaporanApi` memakai `CacheClient`
sebagai client bawaan.

## Pengujian

```bash
cd mobile
flutter analyze
flutter test
```

Hasil di lingkungan pengembangan:

- `flutter analyze`: **No issues found**;
- `flutter test`: **35 test lulus**;
- uji backend Pertemuan 11: **23 pemeriksaan lulus**.

### Skenario cache yang diuji

| Skenario | Harapan | Hasil |
|---|---|---|
| Online GET | respons disimpan ke cache, `statusOffline` null | lulus |
| Offline dengan cache | respons 200 dari cache, `statusOffline` terisi | lulus |
| Offline tanpa cache | galat asli dilempar, `statusOffline` tetap null | lulus |
| POST | tidak disimpan; POST offline tidak dilayani cache | lulus |
| Akun lain | tidak memakai cache akun pertama | lulus |
| Keluar | cache dan sesi dihapus | lulus |

### Skenario backend Tugas (a)

| No | Skenario | Hasil |
|---|---|---|
| 1 | Register Budi | 201 |
| 2 | Target awal | 20.000 |
| 3 | Register email sama | 409 |
| 4 | Login | access + refresh token |
| 5 | `GET /users/me` | 200, tanpa `password_hash` |
| 6 | `PATCH` target 35.000 | 200 dan tersimpan |
| 7 | `GET` setelah PATCH | target ikut berubah |
| 8 | `PATCH` nama | 200; target tetap |
| 9 | Target negatif / > 10 juta | 422 |
| 10 | Nama spasi saja | 422 |
| 11 | Tanpa token / token palsu | 401 |
| 12 | Register Ani | target Ani tetap 20.000 |
| 13 | Isolasi kegiatan | daftar Ani kosong |

Bukti teks ada di `../docs/tugas11-hasil-analyze.txt`,
`../docs/tugas11-hasil-tes-flutter.txt`, dan
`../docs/tugas11-hasil-tes-backend.txt`.

## Menjalankan backend

Dengan Docker Compose:

```bash
cp .env.example .env
docker compose up -d --build
docker compose logs api | grep alembic
```

Tanpa Docker (SQLite untuk pengujian):

```bash
cd backend
export DATABASE_URL=sqlite:////tmp/tabungku11.db
export JWT_SECRET=kunci-uji-yang-panjang
alembic upgrade head
uvicorn app.main:app --reload
```

Swagger UI tersedia di `http://localhost:8000/docs`. Untuk mencoba
`PATCH /users/me`, klik **Authorize**, isi email dan password, lalu kirim
`{"target_harian": 35000}`.

## Catatan

- Cache hanya untuk GET. Perubahan data tetap membutuhkan server; saat offline
  operasi tulis gagal dan ditampilkan lewat `SnackBar`.
- Data cache bisa usang bila server berubah dari perangkat lain. Banner
  offline menampilkan waktu terakhir data diambil agar pengguna mengetahuinya.
- Cache dihapus saat logout agar data akun sebelumnya tidak terbaca akun
  berikutnya.
- `flutter test` tetap menjalankan test SQLite Pertemuan 7 karena `DbHelper`
  tidak dihapus.
