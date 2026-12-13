import 'package:flutter/foundation.dart';

/// Alamat bawaan emulator Android untuk mengakses localhost di laptop.
/// Untuk iOS atau HP fisik, jalankan dengan --dart-define=API_URL=...
///
/// Dibuat sebagai ValueNotifier agar alamat API dapat diubah saat aplikasi
/// berjalan (misalnya dari halaman Pengaturan).
final apiUrl = ValueNotifier<String>(
  const String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8000'),
);

/// Batas waktu tunggu setiap permintaan ke server.
const batasWaktu = Duration(seconds: 10);
