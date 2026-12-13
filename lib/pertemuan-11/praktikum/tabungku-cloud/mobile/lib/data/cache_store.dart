import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Satu isi cache beserta waktu data tersebut disimpan.
class CacheEntry {
  final String isi;
  final DateTime waktu;

  const CacheEntry(this.isi, this.waktu);
}

/// Kontrak penyimpanan cache. Versi memori dipakai unit test agar tidak
/// membutuhkan SQLite atau server.
abstract class CacheStore {
  Future<CacheEntry?> baca(String kunci);
  Future<void> tulis(String kunci, String isi, DateTime waktu);
  Future<void> hapusSemua();
}

/// Cache yang dipakai aplikasi. Test dapat menggantinya dengan
/// [MemoryCacheStore].
CacheStore penyimpanCache = SqliteCacheStore();

/// Tugas (b): cache network-first di SQLite (tabungku_cache.db).
class SqliteCacheStore implements CacheStore {
  static Database? _db;

  static Future<Database> get _database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'tabungku_cache.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cache (
            kunci TEXT PRIMARY KEY,
            isi TEXT NOT NULL,
            waktu TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  @override
  Future<CacheEntry?> baca(String kunci) async {
    final db = await _database;
    final rows = await db.query(
      'cache',
      where: 'kunci = ?',
      whereArgs: [kunci],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return CacheEntry(
      row['isi'] as String,
      DateTime.parse(row['waktu'] as String),
    );
  }

  @override
  Future<void> tulis(String kunci, String isi, DateTime waktu) async {
    final db = await _database;
    await db.insert('cache', {
      'kunci': kunci,
      'isi': isi,
      'waktu': waktu.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> hapusSemua() async {
    final db = await _database;
    await db.delete('cache');
  }
}

/// Versi memori untuk unit test.
class MemoryCacheStore implements CacheStore {
  final Map<String, CacheEntry> _isi = {};

  int get jumlah => _isi.length;

  @override
  Future<CacheEntry?> baca(String kunci) async => _isi[kunci];

  @override
  Future<void> tulis(String kunci, String isi, DateTime waktu) async {
    _isi[kunci] = CacheEntry(isi, waktu);
  }

  @override
  Future<void> hapusSemua() async => _isi.clear();
}
