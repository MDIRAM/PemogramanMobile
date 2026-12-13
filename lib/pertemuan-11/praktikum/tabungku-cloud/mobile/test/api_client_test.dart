import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/config/api_config.dart';
import 'package:tabungku/data/cache_store.dart';
import 'package:tabungku/models/pengguna.dart';
import 'package:tabungku/services/api_client.dart';
import 'package:tabungku/services/auth_api.dart';
import 'package:tabungku/services/token_storage.dart';
import 'package:tabungku/state/sesi.dart';

void main() {
  late MemoryTokenStorage storage;

  setUp(() {
    ApiClient.resetRefreshUntukUji();
    storage = MemoryTokenStorage();
    penyimpanToken = storage;
    penyimpanCache = MemoryCacheStore();
    accessToken = null;
    refreshToken = null;
    pengguna.value = null;
    apiUrl.value = 'http://contoh.test';
  });

  http.Response pasanganBaru() => http.Response(
    jsonEncode({
      'access_token': 'access-baru',
      'refresh_token': 'refresh-baru',
      'token_type': 'bearer',
    }),
    200,
    headers: {'content-type': 'application/json'},
  );

  test('ApiClient menambahkan header Authorization', () async {
    String? header;
    final mock = MockClient((req) async {
      header = req.headers['authorization'];
      return http.Response('[]', 200);
    });
    final client = ApiClient(inner: mock, authApi: AuthApi(client: mock));
    accessToken = 'token-abc';

    final res = await client.get(
      Uri.parse('http://contoh.test/kegiatan'),
    );

    expect(res.statusCode, 200);
    expect(header, 'Bearer token-abc');
  });

  test('401 memicu refresh, menyimpan token, lalu mengulang sekali', () async {
    var permintaanKegiatan = 0;
    var permintaanRefresh = 0;
    final mock = MockClient((req) async {
      if (req.url.path == '/auth/refresh') {
        permintaanRefresh++;
        expect(
          (jsonDecode(req.body) as Map<String, dynamic>)['refresh_token'],
          'refresh-lama',
        );
        return pasanganBaru();
      }
      if (req.url.path == '/kegiatan') {
        permintaanKegiatan++;
        if (req.headers['authorization'] == 'Bearer access-baru') {
          return http.Response('[]', 200);
        }
        return http.Response(
          jsonEncode({'detail': 'Token tidak valid'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('tidak ditemukan', 404);
    });
    final client = ApiClient(inner: mock, authApi: AuthApi(client: mock));
    accessToken = 'access-lama';
    refreshToken = 'refresh-lama';
    storage.data[kunciRefreshToken] = 'refresh-lama';

    final res = await client.get(
      Uri.parse('http://contoh.test/kegiatan'),
    );

    expect(res.statusCode, 200);
    expect(permintaanKegiatan, 2);
    expect(permintaanRefresh, 1);
    expect(accessToken, 'access-baru');
    expect(refreshToken, 'refresh-baru');
    expect(storage.data[kunciAccessToken], 'access-baru');
    expect(storage.data[kunciRefreshToken], 'refresh-baru');
  });

  test('tiga request 401 bersamaan hanya memicu satu refresh', () async {
    var permintaanRefresh = 0;
    final mock = MockClient((req) async {
      if (req.url.path == '/auth/refresh') {
        permintaanRefresh++;
        await Future.delayed(const Duration(milliseconds: 50));
        return pasanganBaru();
      }
      if (req.url.path == '/laporan/harian') {
        if (req.headers['authorization'] == 'Bearer access-baru') {
          return http.Response('{}', 200);
        }
        await Future.delayed(const Duration(milliseconds: 20));
        return http.Response('{"detail":"kedaluwarsa"}', 401);
      }
      return http.Response('tidak ditemukan', 404);
    });
    final client = ApiClient(inner: mock, authApi: AuthApi(client: mock));
    accessToken = 'access-lama';
    refreshToken = 'refresh-lama';

    final hasil = await Future.wait([
      for (var i = 0; i < 3; i++)
        client.get(Uri.parse('http://contoh.test/laporan/harian')),
    ]);

    expect(hasil.map((r) => r.statusCode), everyElement(200));
    expect(permintaanRefresh, 1);
    expect(accessToken, 'access-baru');
  });

  test('refresh ditolak memanggil hapusSesi (auto-logout)', () async {
    var permintaanRefresh = 0;
    final mock = MockClient((req) async {
      if (req.url.path == '/auth/refresh') {
        permintaanRefresh++;
        return http.Response(
          jsonEncode({'detail': 'Refresh token tidak valid'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{"detail":"kedaluwarsa"}', 401);
    });
    final client = ApiClient(inner: mock, authApi: AuthApi(client: mock));
    accessToken = 'access-lama';
    refreshToken = 'refresh-lama';
    pengguna.value = const Pengguna(
      id: 1,
      nama: 'Budi',
      email: 'budi@contoh.id',
    );
    storage.data[kunciAccessToken] = 'access-lama';
    storage.data[kunciRefreshToken] = 'refresh-lama';

    final res = await client.get(
      Uri.parse('http://contoh.test/kegiatan'),
    );

    expect(res.statusCode, 401);
    expect(permintaanRefresh, 1);
    expect(pengguna.value, isNull);
    expect(accessToken, isNull);
    expect(refreshToken, isNull);
    expect(storage.data, isEmpty);
  });

  test('server refresh tidak dapat dihubungi tidak logout', () async {
    final mock = MockClient((req) async {
      if (req.url.path == '/auth/refresh') {
        throw http.ClientException('server mati');
      }
      return http.Response('{"detail":"kedaluwarsa"}', 401);
    });
    final client = ApiClient(inner: mock, authApi: AuthApi(client: mock));
    accessToken = 'access-lama';
    refreshToken = 'refresh-lama';
    const p = Pengguna(id: 1, nama: 'Budi', email: 'budi@contoh.id');
    pengguna.value = p;
    storage.data[kunciAccessToken] = 'access-lama';
    storage.data[kunciRefreshToken] = 'refresh-lama';

    final res = await client.get(
      Uri.parse('http://contoh.test/kegiatan'),
    );

    expect(res.statusCode, 401);
    expect(pengguna.value, p);
    expect(accessToken, 'access-lama');
    expect(refreshToken, 'refresh-lama');
    expect(storage.data, isNotEmpty);
  });

  test('401 dari /auth/login tidak memicu refresh', () async {
    var permintaanRefresh = 0;
    final mock = MockClient((req) async {
      if (req.url.path == '/auth/refresh') {
        permintaanRefresh++;
        return pasanganBaru();
      }
      return http.Response('{"detail":"Email atau password salah"}', 401);
    });
    final client = ApiClient(inner: mock, authApi: AuthApi(client: mock));
    accessToken = 'token-lama';
    refreshToken = 'refresh-lama';

    final res = await client.post(
      Uri.parse('http://contoh.test/auth/login'),
      body: {'username': 'budi@contoh.id', 'password': 'salah'},
    );

    expect(res.statusCode, 401);
    expect(permintaanRefresh, 0);
    expect(accessToken, 'token-lama');
  });

  test('request hanya diulang sekali walau hasil ulang tetap 401', () async {
    var permintaanKegiatan = 0;
    var permintaanRefresh = 0;
    final mock = MockClient((req) async {
      if (req.url.path == '/auth/refresh') {
        permintaanRefresh++;
        return pasanganBaru();
      }
      permintaanKegiatan++;
      return http.Response('{"detail":"tetap ditolak"}', 401);
    });
    final client = ApiClient(inner: mock, authApi: AuthApi(client: mock));
    accessToken = 'access-lama';
    refreshToken = 'refresh-lama';

    final res = await client.get(
      Uri.parse('http://contoh.test/kegiatan'),
    );

    expect(res.statusCode, 401);
    expect(permintaanKegiatan, 2);
    expect(permintaanRefresh, 1);
  });
}
