import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/pengguna.dart';
import '../state/sesi.dart';
import 'api_client.dart';
import 'api_exception.dart';

class TokenPair {
  final String accessToken;
  final String refreshToken;

  const TokenPair({required this.accessToken, required this.refreshToken});

  factory TokenPair.fromJson(Map<String, dynamic> j) => TokenPair(
    accessToken: j['access_token'] as String,
    refreshToken: j['refresh_token'] as String,
  );
}

/// Layanan autentikasi. Memakai http.Client biasa (bukan ApiClient) supaya
/// login dan refresh tidak pernah memicu percobaan refresh berulang.
class AuthApi {
  final http.Client _client;

  AuthApi({http.Client? client}) : _client = client ?? http.Client();

  static const _json = {'Content-Type': 'application/json'};

  Uri _uri(String path) => Uri.parse('${apiUrl.value}$path');

  http.Response _cek(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    return res;
  }

  Future<Pengguna> daftar(
    String nama,
    String email,
    String password,
  ) async {
    final res = _cek(
      await _client
          .post(
            _uri('/auth/register'),
            headers: _json,
            body: jsonEncode({
              'nama': nama,
              'email': email,
              'password': password,
            }),
          )
          .timeout(batasWaktu),
    );
    return Pengguna.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<Pengguna> masuk(String email, String password) async {
    // Body Map<String, String> otomatis dikirim sebagai form-urlencoded.
    final res = _cek(
      await _client
          .post(
            _uri('/auth/login'),
            body: {'username': email, 'password': password},
          )
          .timeout(batasWaktu),
    );
    final pasangan = TokenPair.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
    final p = await profil(pasangan.accessToken);
    await simpanSesi(pasangan.accessToken, pasangan.refreshToken, p);
    return p;
  }

  Future<Pengguna> profil(String token) async {
    final res = _cek(
      await _client
          .get(
            _uri('/users/me'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(batasWaktu),
    );
    return Pengguna.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  /// Tugas (a): mengubah target harian di server lalu memperbarui profil
  /// tersimpan. Memakai ApiClient agar header Authorization dan refresh token
  /// otomatis ikut.
  Future<Pengguna> ubahTarget(int target, {http.Client? client}) async {
    final c = client ?? ApiClient();
    try {
      final res = _cek(
        await c
            .patch(
              _uri('/users/me'),
              headers: {
                ..._json,
                'Authorization': 'Bearer ${accessToken ?? ''}',
              },
              body: jsonEncode({'target_harian': target}),
            )
            .timeout(batasWaktu),
      );
      final p = Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      await perbaruiProfil(p);
      return p;
    } finally {
      if (client == null) c.close();
    }
  }

  Future<TokenPair> segarkan(String refresh) async {
    final res = _cek(
      await _client
          .post(
            _uri('/auth/refresh'),
            headers: _json,
            body: jsonEncode({'refresh_token': refresh}),
          )
          .timeout(batasWaktu),
    );
    return TokenPair.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<void> gantiPassword(
    String passwordLama,
    String passwordBaru,
  ) async {
    _cek(
      await _client
          .post(
            _uri('/auth/ganti-password'),
            headers: {
              ..._json,
              'Authorization': 'Bearer ${accessToken ?? ''}',
            },
            body: jsonEncode({
              'password_lama': passwordLama,
              'password_baru': passwordBaru,
            }),
          )
          .timeout(batasWaktu),
    );
  }

  void close() => _client.close();
}
