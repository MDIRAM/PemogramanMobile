# TabungKu Cloud — Pertemuan 10

Pertemuan 10 menambahkan autentikasi JWT dan data per pengguna ke proyek
TabungKu Cloud hasil Pertemuan 9. Password disimpan sebagai hash Argon2,
setiap kegiatan memiliki `user_id`, dan seluruh endpoint kegiatan/laporan
hanya mengembalikan data milik pengguna yang sedang login.

Bagian tugas juga dikerjakan: access token berumur pendek, refresh token
berumur panjang, endpoint `POST /auth/refresh`, serta auto-refresh dan
auto-logout di `ApiClient` Flutter. Beberapa request 401 yang terjadi
bersamaan hanya memicu satu refresh.

## Struktur folder

```text
tabungku-cloud/
  docker-compose.yml              mysql, api, adminer + JWT_SECRET
  .env.example                    contoh JWT_SECRET dan umur token
  backend/
    alembic/versions/
      0001_buat_tabel_kegiatan.py
      0002_users_dan_pemilik_kegiatan.py
    app/
      config.py                   jwt_secret, algoritma, umur token
      models.py                   User, Kegiatan(user_id, user)
      schemas.py                  UserCreate, UserOut, Token, ...
      security.py                 hash Argon2 + encode/decode JWT
      deps.py                     get_current_user, DbSession, UserAktif
      main.py
      routers/
        auth.py                   register, login, me, refresh, ganti-password
        kegiatan.py               CRUD terfilter user_id
        laporan.py                laporan terfilter user_id
  mobile/
    lib/
      models/pengguna.dart
      services/
        api_client.dart           header Authorization + refresh otomatis
        auth_api.dart             daftar, masuk, profil, segarkan
        token_storage.dart        SecureTokenStorage + MemoryTokenStorage
        kegiatan_api.dart         client bawaan ApiClient()
        laporan_api.dart          client bawaan ApiClient()
      state/sesi.dart             pengguna, accessToken, muat/simpan/hapus sesi
      pages/
        login_page.dart
        register_page.dart
      utils/validasi_password.dart
      main.dart                   rute '/' memilih Login atau Shell
    test/
      auth_api_test.dart
      api_client_test.dart
      kegiatan_api_test.dart
      laporan_api_test.dart
      health_service_test.dart
  dokumentasi/
    bukti-isolasi-data.sh         skrip curl untuk Tugas
    bukti-isolasi-data.txt        hasil eksekusi skrip
```

## Konfigurasi

`.env.example` memuat:

```dotenv
JWT_SECRET=ganti_dengan_kunci_acak_minimal_32_karakter
ACCESS_TOKEN_MENIT=15
REFRESH_TOKEN_HARI=7
```

Buat kunci acak dengan:

```bash
python3 -c "import secrets; print(secrets.token_hex(32))"
```

`docker-compose.yml` meneruskan `JWT_SECRET`, `ACCESS_TOKEN_MENIT`, dan
`REFRESH_TOKEN_HARI` ke container API. Bila `JWT_SECRET` berubah, semua token
lama otomatis tidak valid dan pengguna harus login ulang.

## Menjalankan

Dengan Docker Compose:

```bash
cp .env.example .env
docker compose up -d --build
docker compose logs api | grep alembic
# Running upgrade 0001 -> 0002, users dan pemilik kegiatan
docker compose exec api alembic current
# 0002 (head)
docker compose exec api alembic check
# No new upgrade operations detected.
```

Tanpa Docker (misalnya SQLite untuk pengujian):

```bash
cd backend
export DATABASE_URL=sqlite:////tmp/tabungku10.db
export JWT_SECRET=kunci-uji-yang-panjang
alembic upgrade head
uvicorn app.main:app --reload
```

Swagger UI: `http://localhost:8000/docs`. Klik **Authorize**, isi
`username` dengan email dan `password`, lalu token dipakai otomatis.

## Endpoint

| Method | URL | Auth | Keterangan |
|---|---|---|---|
| POST | `/auth/register` | — | 201; 409 bila email sudah terdaftar |
| POST | `/auth/login` | — | Form `username` (email) + `password`; 200 berisi access + refresh token |
| POST | `/auth/refresh` | — | JSON `{"refresh_token": "..."}`; menolak access token |
| GET | `/users/me` | Bearer | Profil tanpa `password_hash` |
| POST | `/auth/ganti-password` | Bearer | Latihan 1; 204 bila password lama benar |
| GET | `/kegiatan` | Bearer | Daftar milik user; filter, urut, pagination |
| GET | `/kegiatan/{id}` | Bearer | 404 bila bukan milik user |
| POST | `/kegiatan` | Bearer | 201; `user_id` diisi dari token |
| PUT | `/kegiatan/{id}` | Bearer | Ganti seluruh data milik user |
| PATCH | `/kegiatan/{id}` | Bearer | Ubah sebagian, divalidasi ulang |
| DELETE | `/kegiatan/{id}` | Bearer | 204; 404 bila bukan milik user |
| GET | `/laporan/harian` | Bearer | Hanya menghitung data user |
| GET | `/laporan/rentang` | Bearer | Maksimal 31 hari, hanya data user |

## Alur JWT

1. `POST /auth/login` memverifikasi password Argon2 dan membalas:

   ```json
   {
     "access_token": "eyJ...",
     "refresh_token": "eyJ...",
     "token_type": "bearer"
   }
   ```

2. Access token berisi `sub`, `jenis: "access"`, `iat`, dan `exp` (15 menit).
   Refresh token berisi `jenis: "refresh"` dan `exp` 7 hari.
3. `get_current_user` hanya menerima `jenis == "access"`. Refresh token yang
   dipakai sebagai Bearer ditolak 401.
4. `POST /auth/refresh` hanya menerima `jenis == "refresh"` dan menolak akun
   nonaktif dengan 403.
5. Data pengguna lain dibalas 404, bukan 403, agar keberadaan id tidak dapat
   ditebak.

## Migrasi 0002

Revisi `0002` membuat tabel `users`, menghapus data kegiatan lama (data uji
Pertemuan 9 belum punya pemilik), lalu menambah kolom `user_id NOT NULL`,
indeks `ix_kegiatan_user_id`, dan foreign key `fk_kegiatan_user` dengan
`ON DELETE CASCADE`. Pada SQLite, bagian ini memakai `batch_alter_table`
karena SQLite tidak mendukung `ADD CONSTRAINT`.

Downgrade `0002 -> 0001` juga diuji dan berhasil, kemudian `upgrade head`
dijalankan kembali.

## Flutter

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
```

Hasil di lingkungan pengembangan:

- `flutter analyze`: **No issues found**
- `flutter test`: **25 test lulus**

Alur aplikasi:

- `main()` memanggil `muatSesi()` sebelum `runApp`.
- Rute `/` memakai `ValueListenableBuilder<Pengguna?>`: `null` menampilkan
  `LoginPage`, selain itu `ShellPage`.
- Login mengirim form `username`/`password`, mengambil profil, lalu
  `simpanSesi()` menyimpan access token, refresh token, dan profil ke
  `flutter_secure_storage`.
- `ApiClient` menambahkan `Authorization: Bearer ...` ke setiap request.
- Saat 401, `ApiClient` memanggil `/auth/refresh`, menyimpan pasangan token
  baru, lalu mengulang request **sekali**.
- Tiga request yang gagal bersamaan menunggu satu `Future` refresh statis,
  sehingga hanya ada satu permintaan refresh.
- Refresh ditolak (401/403) memanggil `hapusSesi()`; aplikasi kembali ke
  Login. Bila server tidak dapat dihubungi, sesi **tidak** dihapus.
- 401 dari `/auth/login` dan `/auth/refresh` tidak memicu refresh.
- Halaman Pengaturan menampilkan kartu akun dan tombol Keluar dengan dialog
  konfirmasi yang memanggil `hapusSesi()`.
- Inisial nama tampil di AppBar halaman Hari Ini (Latihan 4).

## Hasil uji autentikasi (Bagian G)

Pengujian backend dijalankan dengan `fastapi.testclient` pada database SQLite
sementara. Seluruh **33 pemeriksaan lulus**.

| No | Skenario | Hasil |
|---|---|---|
| 1 | Register Budi, lalu Budi lagi | 201, lalu 409 `Email sudah terdaftar` |
| 2 | Email bukan-email / password tanpa huruf atau angka | 422 |
| 3 | Login password salah dan email tidak ada | 401 dengan pesan sama |
| 4 | GET `/kegiatan` tanpa token | 401 `Not authenticated` |
| 5 | Login Budi, POST kegiatan, GET `/users/me` | 201; profil tanpa `password_hash`; `user_id` terisi |
| 6 | Register + login Ani, GET `/kegiatan` | `[]`; data Budi tidak terlihat |
| 7 | Ani GET/PATCH/DELETE kegiatan Budi | 404; data Budi tetap ada |
| 8 | Ubah satu huruf token | 401 |
| 9 | Hash di database | berawalan `$argon2id$` |

Bukti isolasi data lengkap ada di `dokumentasi/bukti-isolasi-data.txt`.

## Hasil uji tugas refresh token

| Skenario | Hasil |
|---|---|
| Login membalas access + refresh | 200; payload `jenis` berbeda; access 15 menit, refresh 10.080 menit |
| Refresh dengan refresh token | 200; pasangan token baru |
| Refresh token dipakai sebagai Bearer | 401 |
| Access token dikirim ke `/auth/refresh` | 401 |
| Refresh token palsu | 401 |
| Refresh akun nonaktif | 403 |
| Access token akun nonaktif | 403 |
| Auto-refresh di Flutter | 401 -> refresh -> ulang request sekali -> 200 |
| Tiga request 401 bersamaan | hanya satu panggilan `/auth/refresh` |
| Refresh ditolak | `hapusSesi()`; pengguna menjadi null |
| Server refresh tidak dapat dihubungi | tidak logout; token lama dipertahankan |
| 401 dari `/auth/login` | tidak memicu refresh |
| Ulangan tetap 401 | hanya satu refresh, request diulang sekali |

## Latihan mandiri

1. **Ganti password** — `POST /auth/ganti-password` dengan
   `{"password_lama": "...", "password_baru": "..."}`. Password lama salah
   dibalas 400; berhasil dibalas 204. Login memakai password lama lalu gagal
   401, password baru berhasil.
2. **Access token 1 menit** — server dijalankan dengan
   `ACCESS_TOKEN_MENIT=1`. Panggilan `/users/me` sebelum 1 menit membalas
   200; setelah 65 detik membalas 401 dengan pesan
   `Token tidak valid atau sudah kedaluwarsa`.
3. **Validasi password** — Pydantic dan form Flutter sama-sama menolak
   password tanpa huruf atau tanpa angka, minimal 8 karakter.
4. **Inisial di AppBar** — `Pengguna.inisial` mengambil huruf awal nama
   depan dan nama belakang, lalu ditampilkan pada `CircleAvatar` di AppBar.

## Catatan pengujian

Validasi utama dijalankan pada stack Docker yang sesungguhnya (MySQL 8.4),
bukan hanya SQLite:

```bash
docker compose up -d --build
docker compose logs api | grep "Running upgrade"
# Running upgrade  -> 0001, buat tabel kegiatan
# Running upgrade 0001 -> 0002, users dan pemilik kegiatan
docker compose exec api alembic current
# 0002 (head)
docker compose exec api alembic check
# No new upgrade operations detected.
```

Pemeriksaan langsung pada MySQL memastikan:

- `password_hash` berawalan `$argon2id$`;
- indeks `ix_kegiatan_user_id` ada pada tabel `kegiatan`;
- foreign key `fk_kegiatan_user` mengarah ke `users.id` dengan
  `ON DELETE CASCADE`.

Seluruh skenario Bagian G, isolasi data, dan refresh token dijalankan ulang
terhadap API Docker di `http://127.0.0.1:8000`. Bukti lengkap ada di
`dokumentasi/bukti-isolasi-data-docker.txt`.

SQLite tetap dipakai sebagai pengujian tambahan yang cepat (tanpa Docker)
untuk `fastapi.testclient` dan `flutter test`. Hasilnya:

- `dokumentasi/hasil-tes-backend.txt` — 33 pemeriksaan lulus;
- `dokumentasi/hasil-tes-flutter.txt` — 25 test lulus;
- `dokumentasi/hasil-analyze.txt` — `No issues found`.

Untuk menghentikan stack setelah selesai:

```bash
docker compose down
```
