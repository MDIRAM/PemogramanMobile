import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../data/cache_store.dart';
import '../state/sesi.dart';
import 'api_client.dart';

/// Waktu data cache dipakai karena jaringan gagal; null berarti sedang
/// menampilkan data langsung dari server.
final statusOffline = ValueNotifier<DateTime?>(null);

/// Tugas (b): network first.
///
/// - GET yang berhasil (200) disimpan ke cache.
/// - Bila jaringan gagal/timeout, isi cache dikembalikan sebagai respons 200
///   dan [statusOffline] diisi waktu data tersebut.
/// - Request selain GET tidak pernah di-cache.
/// - Kunci cache memuat id pengguna + URL agar data dua akun tidak tertukar.
class CacheClient extends http.BaseClient {
  final http.Client _inner;

  CacheClient({http.Client? inner}) : _inner = inner ?? ApiClient();

  static String? kunci(int? userId, Uri url) =>
      userId == null ? null : '$userId|$url';

  static String? kunciUntuk(Uri url) => kunci(pengguna.value?.id, url);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final kunci = kunciUntuk(request.url);
    if (request.method != 'GET' || kunci == null) {
      return _inner.send(request);
    }

    try {
      final respons = await _inner.send(request).timeout(batasWaktu);
      if (respons.statusCode != 200) {
        return respons;
      }

      final bytes = await respons.stream.toBytes().timeout(batasWaktu);
      await penyimpanCache.tulis(
        kunci,
        utf8.decode(bytes, allowMalformed: true),
        DateTime.now(),
      );
      statusOffline.value = null;
      return http.StreamedResponse(
        Stream.value(bytes),
        respons.statusCode,
        headers: respons.headers,
        reasonPhrase: respons.reasonPhrase,
        request: respons.request,
      );
    } catch (_) {
      final entry = await penyimpanCache.baca(kunci);
      if (entry == null) rethrow;
      statusOffline.value = entry.waktu;
      return http.StreamedResponse(
        Stream.value(utf8.encode(entry.isi)),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    }
  }

  @override
  void close() => _inner.close();
}
