import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabungku/config/api_config.dart';
import 'package:tabungku/data/kegiatan_repository.dart';
import 'package:tabungku/models/kategori.dart';
import 'package:tabungku/models/kegiatan.dart';
import 'package:tabungku/pages/form_kegiatan_page.dart';
import 'package:tabungku/services/laporan_api.dart';

/// Repository palsu untuk menguji chip kategori tanpa server.
class FakeKategoriRepository implements KegiatanRepository {
  FakeKategoriRepository(this.kategori);

  List<Kategori> kategori;
  final ditambah = <Kegiatan>[];

  @override
  Future<List<Kategori>> daftarKategori() async => kategori;

  @override
  Future<List<Kegiatan>> pada(String tanggal) async => [];

  @override
  Future<Ringkasan> ringkasan(String tanggal) async => Ringkasan(
    jumlahKegiatan: 0,
    selesai: 0,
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
  ) async => [];

  @override
  Future<void> tambah(Kegiatan k) async => ditambah.add(k);

  @override
  Future<void> ubah(Kegiatan k) async {}

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {}

  @override
  Future<void> hapus(int id) async {}
}

Future<void> _pilihPengeluaran(WidgetTester tester) async {
  await tester.tap(find.byType(DropdownButtonFormField<Tipe>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('PENGELUARAN').last);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() {
    // Kembalikan repository bawaan agar tidak bocor ke test lain.
    repo = modeData == 'lokal' ? SqliteKegiatanRepository() : ApiKegiatanRepository();
  });

  testWidgets('chip kategori berasal dari repository', (tester) async {
    repo = FakeKategoriRepository([
      ...kategoriBawaan,
      const Kategori(id: 6, nama: 'Kos'),
    ]);

    await tester.pumpWidget(const MaterialApp(home: FormKegiatanPage()));
    await tester.pumpAndSettle();
    await _pilihPengeluaran(tester);

    expect(find.widgetWithText(ChoiceChip, 'Makan'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Kos'), findsOneWidget);
  });

  testWidgets('pengeluaran tanpa kategori ditolak', (tester) async {
    final fake = FakeKategoriRepository(kategoriBawaan);
    repo = fake;

    await tester.pumpWidget(const MaterialApp(home: FormKegiatanPage()));
    await tester.pumpAndSettle();
    await _pilihPengeluaran(tester);

    await tester.enterText(find.byType(TextFormField).first, 'Makan malam');
    await tester.enterText(find.byType(TextFormField).last, '20000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih kategori pengeluaran'), findsOneWidget);
    expect(fake.ditambah, isEmpty);
  });

  testWidgets('kategori nonaktif milik kegiatan lama tetap tampil terpilih', (
    tester,
  ) async {
    // Hiburan (id 4) sudah nonaktif sehingga tidak ada di daftar server.
    repo = FakeKategoriRepository([
      const Kategori(id: 1, nama: 'Makan'),
      const Kategori(id: 2, nama: 'Transport'),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: FormKegiatanPage(
          kegiatan: Kegiatan(
            id: 9,
            judul: 'Nonton film',
            tanggal: '2026-12-01',
            tipe: Tipe.pengeluaran,
            nominal: 20000,
            kategoriId: 4,
            kategori: 'Hiburan',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Hiburan'),
    );
    expect(chip.selected, isTrue);
  });
}
