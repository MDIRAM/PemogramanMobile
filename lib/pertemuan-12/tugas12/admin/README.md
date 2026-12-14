# TabungKu Admin — Laravel 13 + Filament 5

Dashboard admin untuk mengelola kategori, kegiatan, dan pengguna TabungKu.
Panel tersedia di `/admin` dengan branding **TabungKu Admin** (warna Teal).

## Menjalankan

Dari folder induk (`tabungku-cloud`):

```bash
docker compose up -d --build
docker compose exec api python -m scripts.seed_demo
```

Buka <http://localhost:8080/admin> dan masuk dengan akun dari `.env`:

```text
admin@tabungku.test / admin12345
```

## Pengujian

```bash
php artisan test
```

Test memakai MySQL dari Docker Compose karena tabel domain dibuat oleh
Alembic, bukan oleh migrasi Laravel. Pastikan `mysql` dan `api` sudah sehat.

## Catatan

- Migrasi Laravel hanya membuat `admins`, `sessions`, `cache`, dan `jobs`.
- Model `Pengguna`, `Kategori`, dan `Kegiatan` memakai atribut
  `#[Table(...)]` untuk tabel milik Alembic.
- `vendor/`, `.env`, dan aset Filament hasil publikasi tidak disertakan;
  image Docker membuatnya ulang saat start.
