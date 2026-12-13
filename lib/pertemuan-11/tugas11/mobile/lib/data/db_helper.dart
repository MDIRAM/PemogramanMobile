import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/kegiatan.dart';

/// Akses SQLite seperti pertemuan 7. Kelas ini sengaja tidak mengetahui
/// [versiData]; kenaikan versi kini menjadi tugas repository.
class DbHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final path = p.join(await getDatabasesPath(), 'tabungku_p11.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE kegiatan (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            judul TEXT NOT NULL,
            tanggal TEXT NOT NULL,
            selesai INTEGER NOT NULL,
            tipe TEXT NOT NULL,
            nominal INTEGER NOT NULL,
            kategori TEXT NOT NULL
          )
        ''');
      },
    );
  }

  static Future<int> tambah(Kegiatan k) async {
    final db = await database;
    return db.insert('kegiatan', k.toMap());
  }

  static Future<int> ubah(Kegiatan k) async {
    final db = await database;
    return db.update(
      'kegiatan',
      k.toMap(),
      where: 'id = ?',
      whereArgs: [k.id],
    );
  }

  static Future<int> hapus(int id) async {
    final db = await database;
    return db.delete('kegiatan', where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<Kegiatan>> padaTanggal(String tanggal) async {
    final db = await database;
    final res = await db.query(
      'kegiatan',
      where: 'tanggal = ?',
      whereArgs: [tanggal],
    );
    return res.map((m) => Kegiatan.fromMap(m)).toList();
  }

  static Future<Ringkasan> ringkasan(String tanggal) async {
    final db = await database;
    final hasil = await db.rawQuery(
      '''
      SELECT COUNT(*) AS jumlah,
             COALESCE(SUM(selesai), 0) AS selesai,
             COALESCE(SUM(CASE WHEN tipe = 'pemasukan' THEN nominal END), 0) AS masuk,
             COALESCE(SUM(CASE WHEN tipe = 'pengeluaran' THEN nominal END), 0) AS keluar
      FROM kegiatan
      WHERE tanggal = ?
    ''',
      [tanggal],
    );

    final baris = hasil.first;
    return Ringkasan(
      jumlahKegiatan: baris['jumlah'] as int,
      selesai: baris['selesai'] as int,
      pemasukan: baris['masuk'] as int,
      pengeluaran: baris['keluar'] as int,
    );
  }

  static Future<Map<String, int>> pengeluaranPerKategori(String tanggal) async {
    final db = await database;
    final hasil = await db.rawQuery(
      '''
      SELECT kategori, SUM(nominal) AS total
      FROM kegiatan
      WHERE tanggal = ? AND tipe = 'pengeluaran'
      GROUP BY kategori
      ORDER BY total DESC
    ''',
      [tanggal],
    );

    return {
      for (final row in hasil)
        row['kategori'] as String: (row['total'] as int?) ?? 0,
    };
  }
}
