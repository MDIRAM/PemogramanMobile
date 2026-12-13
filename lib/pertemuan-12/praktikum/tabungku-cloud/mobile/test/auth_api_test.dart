import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/config/api_config.dart';
import 'package:tabungku/data/cache_store.dart';
import 'package:tabungku/models/pengguna.dart';
import 'package:tabungku/services/api_client.dart';
import 'package:tabungku/services/api_exception.dart';
import 'package:tabungku/services/auth_api.dart';
import 'package:tabungku/services/token_storage.dart';
import 'package:tabungku/state/sesi.dart';
import 'package:tabungku/utils/validasi_password.dart';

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

  test('login mengirim form dan menyimpan sesi', () async {
    final permintaan = <http.Request>[];
    final client = MockClient((req) async {
      permintaan.add(req);
      if (req.url.path == '/auth/login') {
        expect(req.method, 'POST');
        expect(
          req.headers['content-type'],
          startsWith('application/x-www-form-urlencoded'),
        );
        expect(req.body, contains('username=budi%40contoh.id'));
        expect(req.body, contains('password=rahasia123'));
        return http.Response(
          jsonEncode({
            'access_token': 'access-1',
            'refresh_token': 'refresh-1',
            'token_type': 'bearer',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (req.url.path == '/users/me') {
        expect(req.headers['authorization'], 'Bearer access-1');
        return http.Response(
          jsonEncode({
            'id': 7,
            'nama': 'Budi',
            'email': 'budi@contoh.id',
            'target_harian': 20000,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('tidak ditemukan', 404);
    });

    final p = await AuthApi(client: client).masuk(
      'budi@contoh.id',
      'rahasia123',
    );

    expect(p.id, 7);
    expect(p.nama, 'Budi');
    expect(p.inisial, 'B');
    expect(pengguna.value?.email, 'budi@contoh.id');
    expect(accessToken, 'access-1');
    expect(refreshToken, 'refresh-1');
    expect(storage.data[kunciAccessToken], 'access-1');
    expect(storage.data[kunciRefreshToken], 'refresh-1');
    expect(storage.data[kunciProfilPengguna], contains('budi@contoh.id'));
    expect(permintaan, hasLength(2));
  });

  test('login salah tidak menyimpan sesi', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({'detail': 'Email atau password salah'}),
        401,
        headers: {'content-type': 'application/json'},
      ),
    );

    await expectLater(
      AuthApi(client: client).masuk('budi@contoh.id', 'salah'),
      throwsA(isA<ApiException>()),
    );

    expect(pengguna.value, isNull);
    expect(accessToken, isNull);
    expect(refreshToken, isNull);
    expect(storage.data, isEmpty);
  });

  test('sesi dipulihkan dari storage', () async {
    const p = Pengguna(
      id: 2,
      nama: 'Ani Putri',
      email: 'ani@contoh.id',
    );
    storage.data[kunciAccessToken] = 'access-lama';
    storage.data[kunciRefreshToken] = 'refresh-lama';
    storage.data[kunciProfilPengguna] = jsonEncode(p.toJson());

    await muatSesi();

    expect(pengguna.value?.nama, 'Ani Putri');
    expect(accessToken, 'access-lama');
    expect(refreshToken, 'refresh-lama');
  });

  test('profil storage rusak menghapus sesi', () async {
    storage.data[kunciAccessToken] = 'access-lama';
    storage.data[kunciProfilPengguna] = '{bukan json';

    await muatSesi();

    expect(pengguna.value, isNull);
    expect(accessToken, isNull);
    expect(storage.data, isEmpty);
  });

  test('hapusSesi mengosongkan memori dan storage', () async {
    const p = Pengguna(id: 1, nama: 'Budi', email: 'budi@contoh.id');
    await simpanSesi('access-1', 'refresh-1', p);
    expect(pengguna.value, isNotNull);

    await hapusSesi();

    expect(pengguna.value, isNull);
    expect(accessToken, isNull);
    expect(refreshToken, isNull);
    expect(storage.data, isEmpty);
  });

  test('validasi password minimal satu huruf dan satu angka', () {
    expect(validasiPassword('12345678'), isNotNull);
    expect(validasiPassword('abcdefgh'), isNotNull);
    expect(validasiPassword('abc1'), contains('8'));
    expect(validasiPassword('rahasia123'), isNull);
  });
}
