# TabungKu Mobile — Pertemuan 12

Aplikasi Flutter TabungKu. Mulai Pertemuan 12, chip kategori pengeluaran
diambil dari `GET /kategori`, bukan daftar tetap di kode.

```bash
flutter pub get
flutter analyze
flutter test
flutter run                               # mode API
flutter run --dart-define=MODE_DATA=lokal # mode SQLite lokal
```

Berkas penting:

- `lib/models/kategori.dart` — model `Kategori` + `kategoriBawaan`;
- `lib/services/kategori_api.dart` — `GET /kategori` lewat `CacheClient`;
- `lib/data/kegiatan_repository.dart` — `daftarKategori()` pada kontrak dan
  kedua implementasi;
- `lib/pages/form_kegiatan_page.dart` — chip kategori dari `FutureBuilder`,
  termasuk kategori lama yang sudah dinonaktifkan;
- `test/form_kategori_test.dart` — tiga widget test kategori.

Dokumentasi lengkap ada di [`../README.md`](../README.md) dan laporan
Pertemuan 12.
