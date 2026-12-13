import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/cache_store.dart';
import '../models/pengguna.dart';
import '../services/token_storage.dart';

const kunciAccessToken = 'access_token';
const kunciRefreshToken = 'refresh_token';
const kunciProfilPengguna = 'profil_pengguna';

/// Pengguna yang sedang login; null berarti belum login.
final pengguna = ValueNotifier<Pengguna?>(null);

/// Access token di memori agar tidak membaca storage di setiap request.
String? accessToken;

/// Refresh token di memori (tugas Pertemuan 10).
String? refreshToken;

TokenStorage penyimpanToken = const SecureTokenStorage();

/// Membaca sesi tersimpan saat aplikasi dibuka kembali.
Future<void> muatSesi() async {
  final token = await penyimpanToken.baca(kunciAccessToken);
  final refresh = await penyimpanToken.baca(kunciRefreshToken);
  final profil = await penyimpanToken.baca(kunciProfilPengguna);
  if (token == null || profil == null) {
    accessToken = null;
    refreshToken = null;
    pengguna.value = null;
    return;
  }
  try {
    final p = Pengguna.fromJson(
      jsonDecode(profil) as Map<String, dynamic>,
    );
    accessToken = token;
    refreshToken = refresh;
    pengguna.value = p;
  } catch (_) {
    // Data profil rusak: jangan biarkan aplikasi memakai sesi setengah jadi.
    await hapusSesi();
  }
}

/// Menyimpan sesi setelah register/login berhasil.
Future<void> simpanSesi(
  String token,
  String refresh,
  Pengguna p,
) async {
  await penyimpanToken.tulis(kunciAccessToken, token);
  await penyimpanToken.tulis(kunciRefreshToken, refresh);
  await penyimpanToken.tulis(kunciProfilPengguna, jsonEncode(p.toJson()));
  accessToken = token;
  refreshToken = refresh;
  pengguna.value = p;
}

/// Menyimpan pasangan token baru setelah refresh tanpa menghapus profil.
Future<void> simpanTokenBaru(String token, String refresh) async {
  await penyimpanToken.tulis(kunciAccessToken, token);
  await penyimpanToken.tulis(kunciRefreshToken, refresh);
  accessToken = token;
  refreshToken = refresh;
}

/// Memperbarui profil tersimpan setelah PATCH /users/me (Tugas a).
Future<void> perbaruiProfil(Pengguna p) async {
  await penyimpanToken.tulis(kunciProfilPengguna, jsonEncode(p.toJson()));
  pengguna.value = p;
}

/// Keluar: hapus semua data sesi, cache offline, dan kembali ke halaman Login.
Future<void> hapusSesi() async {
  await penyimpanToken.hapusSemua();
  // Tugas (b): cache berisi data akun; jangan sampai terbaca akun lain.
  await penyimpanCache.hapusSemua();
  accessToken = null;
  refreshToken = null;
  pengguna.value = null;
}
