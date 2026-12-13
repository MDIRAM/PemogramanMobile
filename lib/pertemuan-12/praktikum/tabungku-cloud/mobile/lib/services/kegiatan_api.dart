import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/kegiatan.dart';
import 'api_exception.dart';
import 'cache_client.dart';

/// Lapisan layanan CRUD kegiatan ke TabungKu API.
///
/// Menerima [http.Client] lewat konstruktor supaya mudah diuji dengan
/// MockClient tanpa menjalankan server.
class KegiatanApi {
  final http.Client _client;

  KegiatanApi({http.Client? client}) : _client = client ?? CacheClient();

  static const _json = {'Content-Type': 'application/json'};

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${apiUrl.value}$path').replace(queryParameters: query);

  http.Response _cek(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    return res;
  }

  Future<List<Kegiatan>> daftar({
    String? tanggal,
    Tipe? tipe,
    bool? selesai,
    String? q,
    String urut = 'terbaru',
    int limit = 50,
    int offset = 0,
  }) async {
    final query = <String, String>{
      'urut': urut,
      'limit': '$limit',
      'offset': '$offset',
    };
    if (tanggal != null) query['tanggal'] = tanggal;
    if (tipe != null) query['tipe'] = tipe.name;
    if (selesai != null) query['selesai'] = '$selesai';
    if (q != null) query['q'] = q;

    final res = _cek(
      await _client.get(_uri('/kegiatan', query)).timeout(batasWaktu),
    );
    final data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((e) => Kegiatan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Kegiatan> detail(int id) async {
    final res = _cek(
      await _client.get(_uri('/kegiatan/$id')).timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> tambah(Kegiatan kegiatan) async {
    final res = _cek(
      await _client
          .post(
            _uri('/kegiatan'),
            headers: _json,
            body: jsonEncode(kegiatan.toJson()),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> ubah(int id, Kegiatan kegiatan) async {
    final res = _cek(
      await _client
          .put(
            _uri('/kegiatan/$id'),
            headers: _json,
            body: jsonEncode(kegiatan.toJson()),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> setSelesai(int id, bool selesai) async {
    final res = _cek(
      await _client
          .patch(
            _uri('/kegiatan/$id'),
            headers: _json,
            body: jsonEncode({'selesai': selesai}),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> hapus(int id) async {
    _cek(await _client.delete(_uri('/kegiatan/$id')).timeout(batasWaktu));
  }

  void close() => _client.close();
}
