import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/models/kegiatan.dart';
import 'package:tabungku/services/api_exception.dart';
import 'package:tabungku/services/kegiatan_api.dart';

Map<String, dynamic> _jsonKegiatan({
  int id = 1,
  String judul = 'Makan siang',
  bool selesai = false,
  int nominal = 15000,
  int? kategoriId = 1,
  String kategori = 'Makan',
}) => {
  'id': id,
  'judul': judul,
  'tanggal': '2026-10-06',
  'selesai': selesai,
  'tipe': 'pengeluaran',
  'nominal': nominal,
  'kategori_id': kategoriId,
  'kategori': kategori,
  'created_at': '2026-10-06T08:00:00',
  'updated_at': '2026-10-06T08:00:00',
};

void main() {
  final kegiatan = Kegiatan(
    id: 1,
    judul: 'Makan siang',
    tanggal: '2026-10-06',
    selesai: false,
    tipe: Tipe.pengeluaran,
    nominal: 15000,
    kategoriId: 1,
    kategori: 'Makan',
  );

  group('Kegiatan JSON', () {
    test('toJson mengirim kategori_id dan tanpa id', () {
      final json = kegiatan.toJson();

      expect(json['selesai'], isFalse);
      expect(json['tipe'], 'pengeluaran');
      expect(json['kategori_id'], 1);
      expect(json.containsKey('kategori'), isFalse);
      expect(json.containsKey('id'), isFalse);
    });

    test('fromJson membaca respons API', () {
      final hasil = Kegiatan.fromJson(_jsonKegiatan(selesai: true));

      expect(hasil.id, 1);
      expect(hasil.judul, 'Makan siang');
      expect(hasil.selesai, isTrue);
      expect(hasil.tipe, Tipe.pengeluaran);
      expect(hasil.nominal, 15000);
      expect(hasil.kategoriId, 1);
      expect(hasil.kategori, 'Makan');
    });
  });

  group('KegiatanApi', () {
    test('daftar mengirim filter tanggal pada URL', () async {
      final client = MockClient((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, '/kegiatan');
        expect(req.url.queryParameters['tanggal'], '2026-10-06');

        return http.Response(jsonEncode([_jsonKegiatan()]), 200);
      });

      final daftar = await KegiatanApi(client: client)
          .daftar(tanggal: '2026-10-06');

      expect(daftar, hasLength(1));
      expect(daftar.single.judul, 'Makan siang');
    });

    test('tambah mengirim JSON tanpa id', () async {
      final client = MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.headers['content-type'], contains('application/json'));

        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['judul'], 'Makan siang');
        expect(body['selesai'], isFalse);
        expect(body.containsKey('id'), isFalse);

        return http.Response(jsonEncode(_jsonKegiatan()), 201);
      });

      final hasil = await KegiatanApi(client: client).tambah(kegiatan);

      expect(hasil.id, 1);
    });

    test('setSelesai hanya mengirim field selesai', () async {
      final client = MockClient((req) async {
        expect(req.method, 'PATCH');
        expect(req.url.path, '/kegiatan/1');

        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body, {'selesai': true});

        return http.Response(jsonEncode(_jsonKegiatan(selesai: true)), 200);
      });

      final hasil = await KegiatanApi(client: client).setSelesai(1, true);

      expect(hasil.selesai, isTrue);
    });

    test('hapus menerima 204 tanpa isi', () async {
      final client = MockClient((req) async {
        expect(req.method, 'DELETE');
        expect(req.url.path, '/kegiatan/2');
        return http.Response('', 204);
      });

      await KegiatanApi(client: client).hapus(2);
    });

    test('pesan 422 dibaca dari detail', () async {
      final client = MockClient((req) async {
        return http.Response(
          jsonEncode({
            'detail': [
              {
                'loc': ['body', 'nominal'],
                'msg': 'Value error, nominal wajib lebih dari 0',
                'type': 'value_error',
              },
            ],
          }),
          422,
        );
      });

      final api = KegiatanApi(client: client);

      await expectLater(
        api.tambah(kegiatan),
        throwsA(
          isA<ApiException>()
              .having((e) => e.pesan, 'pesan', 'nominal wajib lebih dari 0')
              .having((e) => e.kode, 'kode', 422),
        ),
      );
    });
  });
}
