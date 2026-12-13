import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/services/laporan_api.dart';

void main() {
  test('Ringkasan.fromJson membaca agregat laporan', () {
    final laporan = LaporanHarian.fromJson({
      'tanggal': '2026-10-06',
      'jumlah_kegiatan': 4,
      'selesai': 2,
      'pemasukan': 50000,
      'pengeluaran': 25000,
      'tabungan': 25000,
      'per_kategori': [
        {'kategori': 'Makan', 'total': 15000},
        {'kategori': 'Transport', 'total': 10000},
      ],
    });

    expect(laporan.tanggal, '2026-10-06');
    expect(laporan.jumlahKegiatan, 4);
    expect(laporan.selesai, 2);
    expect(laporan.pemasukan, 50000);
    expect(laporan.pengeluaran, 25000);
    expect(laporan.tabungan, 25000);
    expect(laporan.perKategori.first.kategori, 'Makan');
    expect(laporan.perKategori.first.total, 15000);
  });

  test('harian memanggil endpoint dan mengirim tanggal', () async {
    final client = MockClient((req) async {
      expect(req.method, 'GET');
      expect(req.url.path, '/laporan/harian');
      expect(req.url.queryParameters['tanggal'], '2026-10-06');

      return http.Response(
        jsonEncode({
          'tanggal': '2026-10-06',
          'jumlah_kegiatan': 4,
          'selesai': 2,
          'pemasukan': 50000,
          'pengeluaran': 25000,
          'tabungan': 25000,
          'per_kategori': [
            {'kategori': 'Makan', 'total': 15000},
            {'kategori': 'Transport', 'total': 10000},
          ],
        }),
        200,
      );
    });

    final laporan = await LaporanApi(client: client).harian('2026-10-06');

    expect(laporan.tabungan, 25000);
    expect(laporan.perKategori, hasLength(2));
  });

  test('rentang memanggil endpoint dan membaca hari kosong', () async {
    final client = MockClient((req) async {
      expect(req.method, 'GET');
      expect(req.url.path, '/laporan/rentang');
      expect(req.url.queryParameters['mulai'], '2026-10-05');
      expect(req.url.queryParameters['sampai'], '2026-10-06');

      return http.Response(
        jsonEncode({
          'mulai': '2026-10-05',
          'sampai': '2026-10-06',
          'hari': [
            {
              'tanggal': '2026-10-05',
              'jumlah_kegiatan': 0,
              'selesai': 0,
              'pemasukan': 0,
              'pengeluaran': 0,
              'tabungan': 0,
              'per_kategori': [],
            },
            {
              'tanggal': '2026-10-06',
              'jumlah_kegiatan': 4,
              'selesai': 2,
              'pemasukan': 50000,
              'pengeluaran': 25000,
              'tabungan': 25000,
              'per_kategori': [
                {'kategori': 'Makan', 'total': 15000},
                {'kategori': 'Transport', 'total': 10000},
              ],
            },
          ],
        }),
        200,
      );
    });

    final laporan = await LaporanApi(client: client)
        .rentang('2026-10-05', '2026-10-06');

    expect(laporan.hari, hasLength(2));
    expect(laporan.hari.first.jumlahKegiatan, 0);
    expect(laporan.hari.last.tabungan, 25000);
  });

  test('galat 400 rentang terbaca sebagai ApiException', () async {
    final client = MockClient((req) async {
      return http.Response(
        jsonEncode({'detail': 'Rentang maksimal 31 hari'}),
        400,
      );
    });

    final api = LaporanApi(client: client);

    await expectLater(
      api.rentang('2026-01-01', '2026-12-31'),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'pesan',
          contains('Rentang maksimal 31 hari'),
        ),
      ),
    );
  });
}
