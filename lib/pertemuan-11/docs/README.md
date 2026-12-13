# Dokumentasi Pertemuan 11

Folder ini adalah **satu-satunya folder dokumentasi** untuk Pertemuan 11.
Semua gambar hasil, bukti pengujian, dan skrip pendukung dikumpulkan di sini;
penjelasan lengkap ada di [README Pertemuan 11](../README.md).

| Folder | Isi |
|---|---|
| [`../praktikum/tabungku-cloud`](../praktikum/tabungku-cloud) | Proyek praktikum Bagian A–F beserta Tugas (a) dan (b). |
| [`../tugas11`](../tugas11) | Salinan proyek untuk pengerjaan Tugas 11 (a dan b). |
| `docs/` | Gambar hasil dan bukti teks (folder ini). |

## Gambar hasil

| Gambar | Keterangan |
|---|---|
| `00-arsitektur-repository.png` | Diagram arsitektur repository. |
| `01-beranda-hari-ini.png` | Halaman Hari Ini. |
| `02-halaman-laporan.png` | Halaman Laporan. |
| `03-form-kegiatan.png` | Form tambah kegiatan. |
| `04-pengaturan-target.png` | Slider target harian di Pengaturan. |
| `05-banner-offline.png` | Banner mode offline. |
| `06-galat-coba-lagi.png` | Galat jaringan dan tombol Coba lagi. |
| `07-hasil-analyze-test.png` | Hasil `flutter analyze` dan `flutter test`. |
| `08-hasil-tes-backend.png` | Hasil pengujian backend. |

![Halaman Hari Ini](01-beranda-hari-ini.png)

Gambar 01–06 dihasilkan dari render widget nyata dengan repository palsu dan
data contoh. Tampilan yang dihasilkan sama dengan aplikasi, tanpa membutuhkan
server pada saat pengambilan gambar.

## Bukti teks

| Berkas | Isi |
|---|---|
| `hasil-analyze.txt` | Keluaran `flutter analyze`. |
| `hasil-tes-flutter.txt` | Keluaran `flutter test` (35 test lulus). |
| `hasil-tes-backend.txt` | Keluaran uji backend Tugas (a) (23 pemeriksaan lulus). |
| `tugas11-hasil-analyze.txt` | Analyze pada salinan `tugas11`. |
| `tugas11-hasil-tes-flutter.txt` | Test pada salinan `tugas11`. |
| `tugas11-hasil-tes-backend.txt` | Uji backend pada salinan `tugas11`. |
| `bukti-isolasi-data.sh` | Skrip curl isolasi data Pertemuan 10. |
| `bukti-isolasi-data.txt` | Hasil skrip pada SQLite. |
| `bukti-isolasi-data-docker.txt` | Hasil skrip pada stack Docker. |

## Menjalankan dokumentasi ulang

```bash
# dari folder mobile masing-masing proyek
flutter analyze | tee ../../docs/hasil-analyze.txt
flutter test    | tee ../../docs/hasil-tes-flutter.txt
```

Laporan lengkap: [`../Laporan Praktikum Pertemuan 11.pdf`](../Laporan%20Praktikum%20Pertemuan%2011.pdf).
