import 'package:intl/intl.dart';

String formatRupiah(int nominal) {
  return NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(nominal);
}

/// Format tanggal untuk API dan SQLite: YYYY-MM-DD.
String fmtTanggal(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

String formatTanggal(DateTime dt) => fmtTanggal(dt);

/// Tanggal panjang untuk judul halaman, misalnya "13 Desember 2026".
String formatTanggalPanjang(DateTime dt) =>
    DateFormat('d MMMM yyyy', 'id_ID').format(dt);

String formatJam(DateTime dt) => DateFormat('HH:mm').format(dt);

DateTime dariTanggal(String tanggal) => DateTime.parse(tanggal);
