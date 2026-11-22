# Latihan Mandiri — TabungKu Cloud (Pertemuan 8)

Proyek ini adalah salinan praktikum A–F dengan jawaban empat latihan mandiri. Salinan menggunakan nama project Compose `tabungku-latihan` supaya container dan volume latihannya terpisah dari folder praktikum.

## Menjalankan proyek

```sh
cp .env.example .env
docker compose up -d --build
docker compose ps
```

API tersedia di `http://localhost:9000`; dokumentasinya di `/docs`. Adminer tersedia di `http://localhost:8081`. MySQL tetap berjalan di port container `3306`, dan dapat diakses dari laptop melalui port `3308` (agar tidak bentrok dengan stack praktikum yang menggunakan `3307`).

Login Adminer: server `mysql`, pengguna dan database sesuai `.env`, lalu masukkan `MYSQL_PASSWORD` sebagai kata sandi.

Jalankan Flutter dari folder `mobile` dengan `flutter pub get` lalu `flutter run`. Alamat default emulator Android pada salinan ini sudah memakai `http://10.0.2.2:9000`. Untuk perangkat lain:

```sh
# Simulator iOS
flutter run --dart-define=API_URL=http://localhost:9000

# HP fisik: ganti alamat dengan IP laptop di jaringan Wi-Fi yang sama
flutter run --dart-define=API_URL=http://192.168.1.10:9000
```

## 1. Endpoint GET /info

Endpoint dibuat di `backend/app/main.py`. Buka `http://localhost:9000/docs` atau panggil:

```sh
curl http://localhost:9000/info
```

Respons memuat nama aplikasi, versi, dan zona waktu dari environment container (`TZ`, bawaan `Asia/Jakarta`).

## 2. Memindahkan port API laptop ke 9000

Mapping Compose sekarang `9000:8000`: angka kiri adalah port laptop dan angka kanan port di container. Uvicorn tetap mendengarkan `8000`; konfigurasi Flutter perlu diarahkan ke port laptop `9000`. Port MySQL tetap `3307:3306`.

## 3. Membuktikan volume MySQL bertahan

Untuk membuat tabel uji, jalankan perintah berikut dari project latihan:

```sh
docker compose exec mysql mysql -u tabungku -p tabungku
```

Masukkan password database, lalu tempel SQL ini di prompt MySQL:

```sql
CREATE TABLE IF NOT EXISTS uji_volume (
    id INT PRIMARY KEY,
    keterangan VARCHAR(100) NOT NULL,
    dibuat_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO uji_volume (id, keterangan)
VALUES (1, 'Data uji volume')
ON DUPLICATE KEY UPDATE keterangan = 'Data uji volume';
SELECT * FROM uji_volume;
```

Keluar dari MySQL dengan `exit`, lalu jalankan `docker compose down` dan `docker compose up -d`. Periksa lagi dengan `docker compose exec mysql mysql -u tabungku -p tabungku -e "SELECT * FROM uji_volume;"`; datanya tetap ada di named volume. Setelah itu, uji `docker compose down -v`, lalu `docker compose up -d`. Tabel sudah terhapus karena volume database ikut dihapus.

## 4. Membandingkan ukuran image Python

Bangun dua image dari source yang sama, satu memakai `python:3.12-slim` dan satu lagi memakai `python:3.12`:

```sh
docker build -f backend/Dockerfile.slim -t tabungku-latihan-api:slim backend
docker build -f backend/Dockerfile.full -t tabungku-latihan-api:full backend
docker image inspect tabungku-latihan-api:slim tabungku-latihan-api:full \
  --format '{{.RepoTags}} {{.Size}} bytes'
```

Hasil pada mesin ini: `slim` **297,162,854 bytes** (sekitar 297 MB), sedangkan `full` **1,722,046,063 bytes** (sekitar 1.72 GB). Ukuran dapat berbeda menurut arsitektur dan versi image. Varian `slim` lebih kecil karena membawa lebih sedikit paket OS.

## Menghentikan layanan

```sh
docker compose down
```

Perintah di atas mempertahankan volume database. Gunakan `docker compose down -v` hanya bila memang ingin mengulang latihan persistensi dari database kosong.
