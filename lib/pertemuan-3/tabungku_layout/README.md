# TabungKu — Ringkasan Tabungan

## Identitas

- Nama: **Muhamad Dika Ramadhan**
- NIM: **20240801045**

## Implementasi

Halaman pada `lib/main.dart` memenuhi rancangan berikut:

- Menggunakan `Scaffold` dengan `AppBar` berjudul **Ringkasan Tabungan**.
- Menampilkan satu `Card` berisi nama tabungan, saldo, target, dan progres yang
  disusun menggunakan `Column` dan `Row`.
- Menampilkan satu baris berisi tiga tombol atau ikon kategori: **Menabung**,
  **Tarik**, dan **Riwayat**.
- Menampilkan daftar sederhana berisi minimal tiga transaksi. Setiap transaksi
  menampilkan judul, tanggal, dan nominal.
- Mengatur jarak dan posisi menggunakan `Padding`, `Container`, `SizedBox`,
  alignment, `mainAxisAlignment`, dan `crossAxisAlignment`.
- Membungkus konten dengan layout responsif dan dapat digulir agar tidak overflow
  pada layar ponsel potret maupun tablet.

## Langkah Pengerjaan

1. Membuat project Flutter bernama `tabungku_layout`.
2. Membuat satu halaman `RingkasanPage` pada `lib/main.dart`.
3. Menambahkan `Scaffold`, `AppBar`, kartu ringkasan, baris kategori, dan daftar
   transaksi.
4. Mengatur hierarki widget, jarak, perataan, dan ukuran elemen.
5. Menguji layout pada ukuran layar ponsel dan tablet.
6. Mengambil dua tangkapan layar hasil aplikasi untuk dokumentasi.

## Menjalankan aplikasi

Pastikan Flutter SDK sudah terpasang, lalu jalankan perintah berikut dari folder
`tabungku_layout`:

```bash
flutter pub get
flutter run
```

## Tangkapan layar

### Ponsel

![Tampilan TabungKu pada ponsel](image/hp.png)

### Tablet

![Tampilan TabungKu pada tablet](image/tablet.png)
