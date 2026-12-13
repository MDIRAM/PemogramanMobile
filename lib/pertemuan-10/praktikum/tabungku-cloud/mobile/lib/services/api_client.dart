import 'package:http/http.dart' as http;

import '../state/sesi.dart';
import 'api_exception.dart';
import 'auth_api.dart';

/// Pembungkus http.Client yang menambahkan header Authorization dan
/// melakukan refresh token otomatis saat menerima 401 (tugas Pertemuan 10).
class ApiClient extends http.BaseClient {
  final http.Client _inner;
  final AuthApi _authApi;

  ApiClient({http.Client? inner, AuthApi? authApi})
    : _inner = inner ?? http.Client(),
      _authApi = authApi ?? AuthApi();

  /// Future refresh yang sedang berjalan. Request yang gagal bersamaan
  /// menunggu future yang sama, sehingga server hanya menerima satu refresh.
  static Future<bool>? _refreshBerjalan;

  /// Dipakai unit test agar state statis tidak bocor antar skenario.
  static void resetRefreshUntukUji() {
    _refreshBerjalan = null;
  }

  static bool _tanpaRefresh(Uri url) {
    final path = url.path;
    return path.endsWith('/auth/login') || path.endsWith('/auth/refresh');
  }

  static http.Request _salin(http.BaseRequest asal, List<int> body) {
    final salinan = http.Request(asal.method, asal.url)
      ..headers.addAll(asal.headers)
      ..followRedirects = asal.followRedirects
      ..maxRedirects = asal.maxRedirects
      ..persistentConnection = asal.persistentConnection;
    // Biarkan http.Request menghitung ulang content-length.
    salinan.headers.remove('content-length');
    if (body.isNotEmpty) {
      salinan.bodyBytes = body;
    }
    return salinan;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = await request.finalize().toBytes();
    final bolehRefresh = !_tanpaRefresh(request.url);

    final pertama = _salin(request, body);
    final token = accessToken;
    if (token != null) {
      pertama.headers['Authorization'] = 'Bearer $token';
    }
    var respons = await _inner.send(pertama);

    if (respons.statusCode != 401 || !bolehRefresh) {
      return respons;
    }

    final berhasil = await _segarkanSekali();
    if (!berhasil) {
      return respons;
    }

    // Ulangi request satu kali dengan access token baru.
    final ulang = _salin(request, body);
    ulang.headers['Authorization'] = 'Bearer $accessToken';
    return _inner.send(ulang);
  }

  Future<bool> _segarkanSekali() {
    final berjalan = _refreshBerjalan;
    if (berjalan != null) return berjalan;

    final baru = _lakukanRefresh();
    _refreshBerjalan = baru;
    baru.whenComplete(() {
      if (identical(_refreshBerjalan, baru)) {
        _refreshBerjalan = null;
      }
    });
    return baru;
  }

  Future<bool> _lakukanRefresh() async {
    final tokenRefresh =
        refreshToken ?? await penyimpanToken.baca(kunciRefreshToken);
    if (tokenRefresh == null) {
      await hapusSesi();
      return false;
    }

    try {
      final pasangan = await _authApi.segarkan(tokenRefresh);
      await simpanTokenBaru(
        pasangan.accessToken,
        pasangan.refreshToken,
      );
      return true;
    } on ApiException catch (e) {
      // Ditolak server (token kedaluwarsa/palsu atau akun nonaktif).
      if (e.kode == 401 || e.kode == 403) {
        await hapusSesi();
      }
      return false;
    } catch (_) {
      // Server tidak dapat dihubungi: jangan logout, coba lagi nanti.
      return false;
    }
  }

  @override
  void close() => _inner.close();
}
