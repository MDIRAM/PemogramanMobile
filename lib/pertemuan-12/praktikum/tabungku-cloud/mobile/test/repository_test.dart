import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/data/kegiatan_repository.dart';
import 'package:tabungku/models/kategori.dart';
import 'package:tabungku/models/kegiatan.dart';
import 'package:tabungku/models/pengguna.dart';
import 'package:tabungku/pages/beranda_page.dart';
import 'package:tabungku/services/kegiatan_api.dart';
import 'package:tabungku/services/laporan_api.dart';
import 'package:tabungku/state/sesi.dart';
import 'package:tabungku/widgets/kegiatan_tile.dart';

/// Repository palsu: tidak membutuhkan server maupun database.
class FakeRepository implements KegiatanRepository {
  List<Kegiatan> daftar = [];
  Object? galat;
  int jumlahPanggil = 0;

  @override
  Future<List<Kegiatan>> pada(String tanggal) async {
    jumlahPanggil++;
    if (galat != null) throw galat!;
    return daftar;
  }

  @override
  Future<Ringkasan> ringkasan(String tanggal) async => Ringkasan(
    jumlahKegiatan: daftar.length,
    selesai: daftar.where((k) => k.selesai).length,
    pemasukan: 0,
    pengeluaran: 0,
  );

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) async => LaporanHarian(
    tanggal: tanggal,
    ringkasan: await ringkasan(tanggal),
    perKategori: const [],
  );

  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) async => [
    MapEntry(mulai, await ringkasan('')),
  ];

  @override
  Future<List<Kategori>> daftarKategori() async => kategoriBawaan;

  @override
  Future<void> tambah(Kegiatan k) async {
    daftar = [...daftar, k];
    versiData.value++;
  }

  @override
  Future<void> ubah(Kegiatan k) async {
    daftar = daftar.map((e) => e.id == k.id ? k : e).toList();
    versiData.value++;
  }

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {
    daftar = daftar.map((e) => e.id == k.id ? e.copyWith(selesai: selesai) : e).toList();
    versiData.value++;
  }

  @override
  Future<void> hapus(int id) async {
    daftar = daftar.where((e) => e.id != id).toList();
    versiData.value++;
  }
}

Widget _app() => const MaterialApp(home: Scaffold(body: BerandaPage()));

void main() {
  final contoh = Kegiatan(
    id: 1,
    judul: 'Makan siang',
    tanggal: '2026-12-13',
    tipe: Tipe.pengeluaran,
    nominal: 15000,
    kategori: 'Makan',
  );

  setUp(() {
    versiData.value = 0;
    pengguna.value = const Pengguna(
      id: 1,
      nama: 'Budi',
      email: 'budi@contoh.id',
    );
  });

  tearDown(() {
    pengguna.value = null;
  });

  testWidgets('galat -> tombol Coba lagi -> data tampil', (tester) async {
    final fake = FakeRepository()..galat = Exception('server mati');
    repo = fake;

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Coba lagi'), findsOneWidget);

    fake.galat = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum ada kegiatan'), findsOneWidget);
  });

  testWidgets('daftar dari repository tampil di KegiatanTile', (tester) async {
    final fake = FakeRepository()..daftar = [contoh];
    repo = fake;

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.byType(KegiatanTile), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(KegiatanTile),
        matching: find.text('Makan siang'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('hapus memicu halaman memuat ulang', (tester) async {
    final fake = FakeRepository()..daftar = [contoh];
    repo = fake;

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    final awal = fake.jumlahPanggil;

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(fake.jumlahPanggil, greaterThan(awal));
    expect(find.textContaining('Belum ada kegiatan'), findsOneWidget);
  });

  test('ApiKegiatanRepository.tambah menaikkan versiData', () async {
    final client = MockClient((req) async {
      expect(req.method, 'POST');
      return http.Response(
        jsonEncode({
          'id': 9,
          'judul': 'Makan siang',
          'tanggal': '2026-12-13',
          'selesai': false,
          'tipe': 'pengeluaran',
          'nominal': 15000,
          'kategori': 'Makan',
          'user_id': 1,
          'created_at': '2026-12-13T08:00:00',
          'updated_at': '2026-12-13T08:00:00',
        }),
        201,
      );
    });
    final apiRepo = ApiKegiatanRepository(
      kegiatan: KegiatanApi(client: client),
      laporan: LaporanApi(client: client),
    );
    final sebelum = versiData.value;

    await apiRepo.tambah(contoh);

    expect(versiData.value, sebelum + 1);
  });
}
