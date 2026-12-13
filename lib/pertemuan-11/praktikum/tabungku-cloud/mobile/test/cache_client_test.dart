import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/data/cache_store.dart';
import 'package:tabungku/models/pengguna.dart';
import 'package:tabungku/services/cache_client.dart';
import 'package:tabungku/services/token_storage.dart';
import 'package:tabungku/state/sesi.dart';

void main() {
  final url = Uri.parse('http://localhost:8000/kegiatan?tanggal=2026-12-13');
  const budi = Pengguna(id: 1, nama: 'Budi', email: 'budi@contoh.id');
  const ani = Pengguna(id: 2, nama: 'Ani', email: 'ani@contoh.id');
  late MemoryCacheStore cache;

  MockClient sukses(String isi) =>
      MockClient((req) async => http.Response(isi, 200));

  MockClient mati() => MockClient((req) async {
    throw http.ClientException('tidak dapat terhubung');
  });

  setUp(() {
    cache = MemoryCacheStore();
    penyimpanCache = cache;
    penyimpanToken = MemoryTokenStorage();
    statusOffline.value = null;
    pengguna.value = budi;
  });

  tearDown(() {
    pengguna.value = null;
    statusOffline.value = null;
  });

  test('online menyimpan respons GET ke cache', () async {
    final isi = jsonEncode([
      {'judul': 'Makan siang'},
    ]);
    final client = CacheClient(inner: sukses(isi));

    final res = await client.get(url);

    expect(res.statusCode, 200);
    expect(res.body, isi);
    expect(cache.jumlah, 1);
    expect(statusOffline.value, isNull);
  });

  test('offline memakai cache dan mengisi statusOffline', () async {
    final isi = jsonEncode([
      {'judul': 'Makan siang'},
    ]);
    await CacheClient(inner: sukses(isi)).get(url);

    final res = await CacheClient(inner: mati()).get(url);

    expect(res.statusCode, 200);
    expect(res.body, isi);
    expect(statusOffline.value, isNotNull);
  });

  test('offline tanpa cache melempar galat', () async {
    await expectLater(
      CacheClient(inner: mati()).get(url),
      throwsA(isA<http.ClientException>()),
    );
    expect(statusOffline.value, isNull);
  });

  test('request selain GET tidak di-cache', () async {
    final client = CacheClient(inner: sukses('{"id":1}'));

    await client.post(url, body: jsonEncode({'judul': 'Baru'}));
    expect(cache.jumlah, 0);

    // POST saat offline tidak boleh dilayani dari cache GET.
    await expectLater(
      CacheClient(inner: mati()).post(url, body: '{}'),
      throwsA(isA<http.ClientException>()),
    );
  });

  test('akun lain tidak memakai cache akun pertama', () async {
    await CacheClient(inner: sukses('[]')).get(url);

    pengguna.value = ani;

    await expectLater(
      CacheClient(inner: mati()).get(url),
      throwsA(isA<http.ClientException>()),
    );
  });

  test('keluar menghapus cache dan sesi', () async {
    await CacheClient(inner: sukses('[]')).get(url);
    expect(cache.jumlah, 1);

    await hapusSesi();

    expect(cache.jumlah, 0);
    expect(pengguna.value, isNull);
  });
}
