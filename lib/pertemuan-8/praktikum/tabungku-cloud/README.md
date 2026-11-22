# TabungKu Cloud — Pertemuan 8

Proyek ini berisi salinan aplikasi TabungKu praktikum 7, backend FastAPI, dan MySQL yang dijalankan dengan Docker Compose.

## Menjalankan backend

1. Pastikan Docker Engine/Desktop dan plugin Compose aktif.
2. Di folder `tabungku-cloud`, salin `.env.example` menjadi `.env`.
3. Jalankan `docker compose up -d --build`.
4. Tunggu MySQL berstatus `healthy` dengan `docker compose ps`.
5. Buka `http://localhost:8000/health` atau dokumentasi interaktif `http://localhost:8000/docs`.

Untuk menghentikan container, jalankan `docker compose down`. Data MySQL tersimpan di volume `mysql_data`; `docker compose down -v` juga menghapus data tersebut.

## Menjalankan aplikasi Flutter

Di folder `mobile`, jalankan `flutter pub get`, lalu `flutter run`. Alamat default `http://10.0.2.2:8000` ditujukan untuk emulator Android. Simulator iOS dapat memakai `flutter run --dart-define=API_URL=http://localhost:8000`. HP fisik perlu memakai IP laptop yang berada di Wi-Fi yang sama.

Halaman Pengaturan > Status server menampilkan hasil pemeriksaan `/health`, waktu server, dan latensi. Tes layanan tersedia melalui `flutter test`.
