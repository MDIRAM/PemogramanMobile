import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/kategori.dart';
import 'api_exception.dart';
import 'cache_client.dart';

/// Klien daftar kategori. Memakai [CacheClient] agar kategori tetap tersedia
/// saat jaringan gagal (mode offline network-first).
class KategoriApi {
  final http.Client _client;

  KategoriApi({http.Client? client}) : _client = client ?? CacheClient();

  Uri _uri() => Uri.parse('${apiUrl.value}/kategori');

  Future<List<Kategori>> daftar() async {
    final res = await _client.get(_uri()).timeout(batasWaktu);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    final data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((e) => Kategori.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void close() => _client.close();
}
