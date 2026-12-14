# TabungKu Cloud — Tugas 12

Salinan proyek praktikum Pertemuan 12 untuk pengumpulan Tugas 12. Seluruh
Bagian A–I dan Tugas (widget statistik, dua grafik, filter tabel, dan feature
test) sudah ada di dalam folder ini.

Proyek ini adalah kelanjutan TabungKu Pertemuan 11 dengan tiga komponen yang
berjalan bersama:

1. **`backend/`** — FastAPI + SQLAlchemy + Alembic, sumber data kegiatan,
   kategori, laporan, dan autentikasi JWT.
2. **`mobile/`** — aplikasi Flutter yang memakai repository pattern dan kini
   mengambil daftar kategori dari server.
3. **`admin/`** — Laravel 13 + Filament 5 untuk mengelola kategori, kegiatan,
   dan pengguna.

Semua komponen memakai satu database MySQL. Tabel domain (`users`, `kategori`,
`kegiatan`) dibuat dan dimigrasikan oleh **Alembic**; Laravel hanya membuat
tabel miliknya sendiri (`admins`, `sessions`, `cache`, `jobs`).

## Struktur folder

```text
tabungku-cloud/
  docker-compose.yml                 mysql, api, admin, adminer
  .env.example
  backend/
    alembic/versions/
      0001_buat_tabel_kegiatan.py
      0002_users_dan_pemilik_kegiatan.py
      0003_tabel_kategori.py         tabel kategori + migrasi data
    app/
      models.py                      Kategori, Kegiatan.kategori_id
      schemas.py                     KegiatanInput.kategori_id, KategoriOut
      routers/kategori.py            GET /kategori
      routers/kegiatan.py            validasi kategori + joinedload
      routers/laporan.py             laporan per kategori
    scripts/seed_demo.py             3 akun + kegiatan 30 hari
  mobile/
    lib/
      models/kategori.dart           Kategori + kategoriBawaan
      services/kategori_api.dart     GET /kategori lewat CacheClient
      data/kegiatan_repository.dart  daftarKategori() di kontrak + 2 implementasi
      pages/form_kegiatan_page.dart  chip kategori dari FutureBuilder
    test/form_kategori_test.dart     chip dinamis + kategori nonaktif
  admin/
    app/Models/Admin.php             login Filament (tabel admins)
    app/Models/Pengguna.php          #[Table('users')]
    app/Models/Kategori.php          #[Table('kategori')]
    app/Models/Kegiatan.php          #[Table('kegiatan')]
    app/Filament/Resources/          Kategoris, Kegiatans, Penggunas
    app/Filament/Widgets/            StatistikHariIni, PengeluaranPerKategori, ArusKas
    database/migrations/             hanya admins, cache, jobs
    database/seeders/                akun admin pertama
    tests/Feature/                   DashboardTest, KegiatanFilterTest
    Dockerfile, docker/start.sh
```

## Menjalankan seluruh layanan

```bash
cp .env.example .env
docker compose up -d --build
docker compose exec api python -m scripts.seed_demo
```

| Layanan | Alamat |
|---|---|
| API + Swagger | <http://localhost:8000/docs> |
| Dashboard Filament | <http://localhost:8080/admin> |
| Adminer | <http://localhost:8081> |
| MySQL | `localhost:3307` |

Akun admin dibuat oleh `DatabaseSeeder` dari `ADMIN_EMAIL` dan
`ADMIN_PASSWORD` di `.env`:

```text
admin@tabungku.test / admin12345
```

## Bagian A — tabel kategori dan migrasi data

`backend/alembic/versions/0003_tabel_kategori.py`:

1. membuat tabel `kategori(id, nama unik, urutan, aktif, created_at,
   updated_at)` dan mengisi lima kategori awal;
2. menambah kolom `kegiatan.kategori_id` dengan foreign key
   `ON DELETE RESTRICT`;
3. memindahkan teks kategori lama ke id:

```python
op.add_column("kegiatan", sa.Column("kategori_id", sa.Integer(), nullable=True))
op.create_foreign_key(
    "fk_kegiatan_kategori", "kegiatan", "kategori",
    ["kategori_id"], ["id"], ondelete="RESTRICT",
)
op.execute(
    "UPDATE kegiatan k JOIN kategori c ON c.nama = k.kategori "
    "SET k.kategori_id = c.id WHERE k.tipe = 'pengeluaran'"
)
op.drop_column("kegiatan", "kategori")
```

`downgrade()` mengembalikan kolom teks dari hasil join, sehingga migrasi dapat
diuji bolak-balik:

```bash
alembic downgrade -1 && alembic upgrade head && alembic check
```

Di MySQL, kolom `kegiatan.kategori_id` menunjuk ke `kategori.id`. Kategori yang
sudah dipakai tidak dapat dihapus; admin menonaktifkannya.

## Bagian B — API kategori

`GET /kategori` hanya mengembalikan kategori aktif, diurutkan menurut `urutan`:

```python
@router.get("", response_model=list[KategoriOut])
def daftar_kategori(db: DbSession, _: UserAktif):
    stmt = (
        select(Kategori)
        .where(Kategori.aktif.is_(True))
        .order_by(Kategori.urutan, Kategori.nama)
    )
    return db.scalars(stmt).all()
```

`KegiatanBase` dan `KegiatanPatch` memakai `kategori_id: int | None`. Validator
mewajibkan kategori untuk pengeluaran dan mengosongkannya untuk tipe lain.
Router memeriksa bahwa kategori ada dan aktif sebelum menyimpan. Daftar
kegiatan dan laporan memakai `joinedload(Kegiatan.kategori)` agar nama kategori
tidak menimbulkan N+1 query.

Respons kegiatan tetap menyertakan `kategori` (nama) di samping `kategori_id`
agar aplikasi lama dan tampilan daftar tidak perlu join sendiri.

## Bagian C — kategori dinamis di Flutter

`KategoriApi.daftar()` memanggil `GET /kategori` lewat `CacheClient`, sehingga
kategori juga tersedia saat offline. Kontrak repository mendapat method baru:

```dart
Future<List<Kategori>> daftarKategori();
```

- `ApiKegiatanRepository` meneruskannya ke `KategoriApi`.
- `SqliteKegiatanRepository` mengembalikan `kategoriBawaan` (id 1–5) agar mode
  lokal tetap berjalan tanpa server.

Form kegiatan membangun chip dari `FutureBuilder<List<Kategori>>`. Bila kegiatan
lama memakai kategori yang sudah dinonaktifkan, kategori itu ditambahkan ke
daftar chip agar kegiatan lama masih dapat disimpan ulang.

Kegiatan lama ber-kategori Hiburan tetap menampilkan chip Hiburan meskipun
Hiburan sudah dinonaktifkan admin.

`Kegiatan.toJson()` mengirim `kategori_id`; `fromJson()` membaca `kategori_id`
dan nama `kategori`. SQLite tetap menyimpan nama, lalu id dicari dari
`kategoriBawaan`.

## Bagian D–F — layanan admin dan login

`docker-compose.yml` menambah service `admin` (FrankenPHP, port 8080) yang
menunggu MySQL dan API sehat. Saat start, `admin/docker/start.sh`:

```sh
until php artisan db:table kategori >/dev/null 2>&1; do sleep 2; done
php artisan migrate --force   # hanya tabel Laravel
php artisan db:seed --force   # akun admin pertama
php artisan filament:upgrade  # publikasi aset CSS/JS
exec frankenphp php-server --root public/ --listen :8080
```

Migrasi bawaan Laravel diubah menjadi tabel `admins` dan
`admin_password_reset_tokens`. Model `Admin` mengimplementasikan `FilamentUser`
dan `canAccessPanel()` mengembalikan `true` untuk lingkungan praktikum.
`config/auth.php` memakai `App\Models\Admin`.

## Bagian G — model Eloquent untuk tabel Alembic

Tabel domain tidak dibuat ulang oleh Laravel. Model memakai atribut PHP:

```php
#[Table('kategori')]
#[Fillable(['nama', 'urutan', 'aktif'])]
class Kategori extends Model
{
    public function kegiatan(): HasMany
    {
        return $this->hasMany(Kegiatan::class, 'kategori_id');
    }
}
```

`Pengguna` memakai `#[Table('users')]`, `const UPDATED_AT = null` karena tabel
`users` hanya memiliki `created_at`, dan cast `aktif` ke boolean. `Kegiatan`
memakai cast `tanggal` date, `selesai` boolean, dan relasi `pengguna` serta
`kategori`.

## Bagian H — tiga Resource Filament

| Resource | Isi | Catatan |
|---|---|---|
| **Kategoris** | nama, urutan, aktif, jumlah kegiatan | `reorderable('urutan')`, hapus disembunyikan bila sudah dipakai |
| **Kegiatans** | tanggal, judul, pengguna, tipe, nominal, kategori, selesai | hanya baca + hapus, infolist detail, tiga filter Tugas |
| **Penggunas** | nama, email, target harian, jumlah kegiatan, aktif | tanpa tombol tambah; akun dibuat dari mobile |

Panel memakai `brandName('TabungKu Admin')`, warna `Color::Teal`,
`FilamentInfoWidget` dihapus, dan `APP_LOCALE=id`.

## Tugas — widget dashboard

`StatistikHariIni` menampilkan empat kartu: pengguna aktif + pendaftar hari
ini, kegiatan hari ini + jumlah selesai dengan sparkline 7 hari, pemasukan, dan
pengeluaran dalam Rupiah.

`PengeluaranPerKategori` adalah grafik donat dengan filter 7/30/365 hari.
`ArusKas` adalah grafik garis 14 hari; hari tanpa data tetap muncul dengan
nilai 0 karena tanggal diisi berurutan, bukan hanya tanggal yang ada di
database.

## Tugas — filter tabel dan feature test

Filter Kegiatan terdiri dari:

- `SelectFilter` kategori dengan relasi `kategori.nama`;
- `SelectFilter` pengguna dengan relasi `pengguna.nama`, dapat dicari;
- `Filter` rentang tanggal berisi dua `DatePicker` dan indikator
  "Dari …" / "Sampai …".

`KegiatanFilterTest` memakai `filterTable()`, `assertCanSeeTableRecords()`, dan
`assertCanNotSeeTableRecords()`. Karena database uji memakai MySQL yang sama
dengan data demo, test mengosongkan tabel kegiatan di dalam transaksi lebih
dulu agar paginasi tabel hanya berisi record buatan test. `DashboardTest`
menguji halaman login/dashboard dan ketiga widget Livewire.

## Latihan Mandiri

- **Pencarian email pada filter Pengguna** — `SelectFilter` pengguna pada tabel
  Kegiatan memakai `->searchable(['nama', 'email'])` dan label opsi
  `nama (email)`.
- **Total pengeluaran per pengguna** — model `Pengguna` memiliki relasi
  `pengeluaran()` (hanya `tipe = pengeluaran`), lalu kolom
  **Total pengeluaran** memakai `->sum('pengeluaran', 'nominal')`.
- **Aksi massal kategori** — `KategoriResource` menambahkan `BulkAction`
  **Nonaktifkan** pada `toolbarActions()` dengan konfirmasi.
- **Validasi Bahasa Indonesia** — `lang/id/validation.php` menerjemahkan pesan
  `required` dan `unique` beserta nama atribut.

Kode yang sama disalin ke `tugas12`. Ketiga latihan pertama diuji otomatis oleh
`tests/Feature/LatihanMandiriTest.php` (3 test, 12 assertion). Jawaban
pertanyaan refleksi ada di [`../docs/README.md`](../docs/README.md).

## Bagian I — hasil uji ujung ke ujung

| No | Tindakan admin | Hasil |
|---|---|---|
| 1 | Tambah kategori **Kos** urutan 6 | `GET /kategori` berisi Kos; chip Kos muncul di form |
| 2 | Geser **Belajar** ke posisi pertama | urutan API menjadi Belajar, Makan, Transport, … |
| 3 | Nonaktifkan **Hiburan** | Hiburan hilang dari chip; kegiatan lama tetap menampilkan Hiburan saat diubah |
| 4 | Coba hapus **Makan** yang terpakai | tombol Hapus tidak tersedia; kategori Kos yang belum dipakai masih bisa dihapus |
| 5 | Nonaktifkan **Budi** | login Budi `403 Akun dinonaktifkan oleh admin`; token lama juga `403` |
| 6 | Tambah kegiatan **Bayar kos** dari API/mobile | muncul di tabel Kegiatan dashboard lengkap dengan nama pengguna |

Rincian hasil keenam skenario dan keluaran pengujian lain dicatat pada
[`../docs/README.md`](../docs/README.md).

## Pengujian

```bash
# Flutter
cd mobile
flutter analyze
flutter test

# Filament (MySQL dari docker compose harus hidup)
cd admin
php artisan test
```

Hasil di lingkungan pengembangan:

- `flutter analyze`: **No issues found**;
- `flutter test`: **38 test lulus**;
- `php artisan test`: **9 test lulus, 38 assertion**;
- migrasi `0003`: upgrade → downgrade → upgrade berhasil;
- uji API: 422 tanpa kategori, 422 id tidak valid, 201 kategori valid,
  PATCH tetap membawa nama kategori, laporan per kategori benar.

## Catatan pengembangan

- Jangan menambahkan migrasi Laravel untuk `users`, `kategori`, atau
  `kegiatan`; jalankan Alembic lebih dulu.
- `admin/vendor` dan aset Filament tidak disimpan di repo. Image Docker
  menjalankan `composer install` dan `php artisan filament:upgrade`.
- Bila dashboard tampil tanpa CSS, jalankan
  `docker compose exec admin php artisan filament:upgrade`.
- Bila container admin berhenti di pesan "Menunggu tabel milik FastAPI",
  periksa `docker compose logs api` dan pastikan Alembic sudah `head`.
- Data contoh dapat diisi ulang dengan
  `docker compose exec api python -m scripts.seed_demo`.
