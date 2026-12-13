import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/kegiatan.dart';
import 'api_exception.dart';
import 'cache_client.dart';

class KategoriTotal {
  final String kategori;
  final int total;

  const KategoriTotal({required this.kategori, required this.total});

  factory KategoriTotal.fromJson(Map<String, dynamic> j) => KategoriTotal(
    kategori: j['kategori'] as String,
    total: j['total'] as int,
  );
}

class LaporanHarian {
  final String tanggal;
  final Ringkasan ringkasan;
  final List<KategoriTotal> perKategori;

  const LaporanHarian({
    required this.tanggal,
    required this.ringkasan,
    this.perKategori = const [],
  });

  factory LaporanHarian.fromJson(Map<String, dynamic> j) => LaporanHarian(
    tanggal: j['tanggal'] as String,
    ringkasan: Ringkasan.fromJson(j),
    perKategori: (j['per_kategori'] as List<dynamic>? ?? const [])
        .map((e) => KategoriTotal.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  int get jumlahKegiatan => ringkasan.jumlahKegiatan;
  int get selesai => ringkasan.selesai;
  int get pemasukan => ringkasan.pemasukan;
  int get pengeluaran => ringkasan.pengeluaran;
  int get tabungan => ringkasan.tabungan;
}

class LaporanRentang {
  final String mulai;
  final String sampai;
  final List<LaporanHarian> hari;

  const LaporanRentang({
    required this.mulai,
    required this.sampai,
    required this.hari,
  });

  factory LaporanRentang.fromJson(Map<String, dynamic> j) => LaporanRentang(
    mulai: j['mulai'] as String,
    sampai: j['sampai'] as String,
    hari: (j['hari'] as List<dynamic>)
        .map((e) => LaporanHarian.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// Lapisan layanan laporan ke TabungKu API.
class LaporanApi {
  final http.Client _client;

  LaporanApi({http.Client? client}) : _client = client ?? CacheClient();

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${apiUrl.value}$path').replace(queryParameters: query);

  http.Response _cek(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    return res;
  }

  Future<LaporanHarian> harian(String tanggal) async {
    final res = _cek(
      await _client
          .get(_uri('/laporan/harian', {'tanggal': tanggal}))
          .timeout(batasWaktu),
    );
    return LaporanHarian.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<LaporanRentang> rentang(String mulai, String sampai) async {
    final res = _cek(
      await _client
          .get(_uri('/laporan/rentang', {'mulai': mulai, 'sampai': sampai}))
          .timeout(batasWaktu),
    );
    return LaporanRentang.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  void close() => _client.close();
}
