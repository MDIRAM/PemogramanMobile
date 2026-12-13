import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../models/kegiatan.dart';
import '../services/kegiatan_api.dart';
import '../services/laporan_api.dart';
import '../utils/format.dart';
import 'db_helper.dart';

/// Naik setiap kali data berubah. Halaman yang menampilkan data
/// mendengarkan notifier ini lalu memuat ulang datanya.
final versiData = ValueNotifier<int>(0);

/// Kontrak sumber data kegiatan. Halaman hanya mengenal kelas abstrak ini,
/// sehingga sumber data (SQLite atau API) dapat ditukar tanpa mengubah UI.
abstract class KegiatanRepository {
  Future<List<Kegiatan>> pada(String tanggal);
  Future<Ringkasan> ringkasan(String tanggal);
  Future<LaporanHarian> laporanHarian(String tanggal);
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  );

  Future<void> tambah(Kegiatan k);
  Future<void> ubah(Kegiatan k);
  Future<void> setSelesai(Kegiatan k, bool selesai);
  Future<void> hapus(int id);
}

/// Repository yang sedang dipakai aplikasi. Test dapat menggantinya
/// dengan repository palsu.
KegiatanRepository repo = modeData == 'lokal'
    ? SqliteKegiatanRepository()
    : ApiKegiatanRepository();

/// Implementasi API: membungkus KegiatanApi (CRUD) dan LaporanApi (agregat)
/// dari pertemuan 9–10. Detail HTTP tidak pernah sampai ke UI.
class ApiKegiatanRepository implements KegiatanRepository {
  final KegiatanApi _kegiatan;
  final LaporanApi _laporan;

  ApiKegiatanRepository({KegiatanApi? kegiatan, LaporanApi? laporan})
    : _kegiatan = kegiatan ?? KegiatanApi(),
      _laporan = laporan ?? LaporanApi();

  @override
  Future<List<Kegiatan>> pada(String tanggal) =>
      _kegiatan.daftar(tanggal: tanggal);

  @override
  Future<Ringkasan> ringkasan(String tanggal) async =>
      (await _laporan.harian(tanggal)).ringkasan;

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) =>
      _laporan.harian(tanggal);

  /// Satu request untuk seluruh rentang, bukan satu request per hari.
  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) async {
    final laporan = await _laporan.rentang(fmtTanggal(mulai), fmtTanggal(sampai));
    return laporan.hari
        .map((h) => MapEntry(dariTanggal(h.tanggal), h.ringkasan))
        .toList();
  }

  @override
  Future<void> tambah(Kegiatan k) async {
    await _kegiatan.tambah(k);
    versiData.value++;
  }

  @override
  Future<void> ubah(Kegiatan k) async {
    await _kegiatan.ubah(k.id!, k);
    versiData.value++;
  }

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {
    await _kegiatan.setSelesai(k.id!, selesai);
    versiData.value++;
  }

  @override
  Future<void> hapus(int id) async {
    await _kegiatan.hapus(id);
    versiData.value++;
  }
}

/// Implementasi SQLite: membungkus DbHelper pertemuan 7. Dipakai saat
/// aplikasi dijalankan dengan --dart-define=MODE_DATA=lokal.
class SqliteKegiatanRepository implements KegiatanRepository {
  @override
  Future<List<Kegiatan>> pada(String tanggal) =>
      DbHelper.padaTanggal(tanggal);

  @override
  Future<Ringkasan> ringkasan(String tanggal) => DbHelper.ringkasan(tanggal);

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) async {
    final ringkasan = await DbHelper.ringkasan(tanggal);
    final perKategori = await DbHelper.pengeluaranPerKategori(tanggal);
    return LaporanHarian(
      tanggal: tanggal,
      ringkasan: ringkasan,
      perKategori: perKategori.entries
          .map((e) => KategoriTotal(kategori: e.key, total: e.value))
          .toList(),
    );
  }

  /// SQLite tidak punya endpoint rentang, jadi ringkasan diambil per hari.
  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) async {
    final hasil = <MapEntry<DateTime, Ringkasan>>[];
    var hari = DateTime(mulai.year, mulai.month, mulai.day);
    final akhir = DateTime(sampai.year, sampai.month, sampai.day);
    while (!hari.isAfter(akhir)) {
      hasil.add(MapEntry(hari, await DbHelper.ringkasan(fmtTanggal(hari))));
      hari = DateTime(hari.year, hari.month, hari.day + 1);
    }
    return hasil;
  }

  @override
  Future<void> tambah(Kegiatan k) async {
    await DbHelper.tambah(k);
    versiData.value++;
  }

  @override
  Future<void> ubah(Kegiatan k) async {
    await DbHelper.ubah(k);
    versiData.value++;
  }

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {
    await DbHelper.ubah(k.copyWith(selesai: selesai));
    versiData.value++;
  }

  @override
  Future<void> hapus(int id) async {
    await DbHelper.hapus(id);
    versiData.value++;
  }
}

/// Data yang dibutuhkan halaman Hari Ini. Dua request berjalan paralel.
class DataHari {
  final List<Kegiatan> kegiatan;
  final Ringkasan ringkasan;

  const DataHari(this.kegiatan, this.ringkasan);
}

/// Data yang dibutuhkan halaman Laporan.
class DataLaporan {
  final Ringkasan ringkasan;
  final List<KategoriTotal> perKategori;
  final List<MapEntry<DateTime, Ringkasan>> tujuhHari;

  const DataLaporan(this.ringkasan, this.perKategori, this.tujuhHari);
}
