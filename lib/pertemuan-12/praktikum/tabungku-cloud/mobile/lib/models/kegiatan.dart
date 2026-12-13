import 'kategori.dart';

enum Tipe { tanpa, pemasukan, pengeluaran }

/// Satu baris kegiatan TabungKu. Model ini dipakai bersama oleh lapisan
/// SQLite (toMap/fromMap) dan API (toJson/fromJson), sehingga repository
/// dapat menukar sumber data tanpa mengubah model.
class Kegiatan {
  final int? id;
  final String judul;
  final String tanggal;
  final bool selesai;
  final Tipe tipe;
  final int nominal;
  final int? kategoriId;

  /// Nama kategori untuk ditampilkan. Pada mode lokal, nama ini yang
  /// disimpan di SQLite; id dicari dari [kategoriBawaan].
  final String kategori;

  Kegiatan({
    this.id,
    required this.judul,
    required this.tanggal,
    this.selesai = false,
    required this.tipe,
    this.nominal = 0,
    this.kategoriId,
    this.kategori = '-',
  });

  Kegiatan copyWith({
    int? id,
    String? judul,
    String? tanggal,
    bool? selesai,
    Tipe? tipe,
    int? nominal,
    int? kategoriId,
    String? kategori,
  }) => Kegiatan(
    id: id ?? this.id,
    judul: judul ?? this.judul,
    tanggal: tanggal ?? this.tanggal,
    selesai: selesai ?? this.selesai,
    tipe: tipe ?? this.tipe,
    nominal: nominal ?? this.nominal,
    kategoriId: kategoriId ?? this.kategoriId,
    kategori: kategori ?? this.kategori,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'judul': judul,
    'tanggal': tanggal,
    'selesai': selesai ? 1 : 0,
    'tipe': tipe.name,
    'nominal': nominal,
    'kategori': kategori,
  };

  factory Kegiatan.fromMap(Map<String, Object?> m) {
    final nama = m['kategori'] as String;
    return Kegiatan(
      id: m['id'] as int?,
      judul: m['judul'] as String,
      tanggal: m['tanggal'] as String,
      selesai: (m['selesai'] as int) == 1,
      tipe: Tipe.values.byName(m['tipe'] as String),
      nominal: m['nominal'] as int,
      kategoriId: kategoriDariNama(nama)?.id,
      kategori: nama,
    );
  }

  /// JSON untuk API: selesai berupa boolean dan id tidak dikirim karena
  /// sudah ada di URL. Kategori dikirim sebagai id, bukan nama.
  Map<String, Object?> toJson() => {
    'judul': judul,
    'tanggal': tanggal,
    'selesai': selesai,
    'tipe': tipe.name,
    'nominal': nominal,
    'kategori_id': kategoriId,
  };

  factory Kegiatan.fromJson(Map<String, dynamic> j) => Kegiatan(
    id: j['id'] as int,
    judul: j['judul'] as String,
    tanggal: j['tanggal'] as String,
    selesai: j['selesai'] as bool,
    tipe: Tipe.values.byName(j['tipe'] as String),
    nominal: j['nominal'] as int,
    kategoriId: j['kategori_id'] as int?,
    kategori: (j['kategori'] as String?) ?? '-',
  );
}

class Ringkasan {
  final int jumlahKegiatan;
  final int selesai;
  final int pemasukan;
  final int pengeluaran;

  Ringkasan({
    required this.jumlahKegiatan,
    required this.selesai,
    required this.pemasukan,
    required this.pengeluaran,
  });

  int get tabungan => pemasukan - pengeluaran;

  factory Ringkasan.fromJson(Map<String, dynamic> j) => Ringkasan(
    jumlahKegiatan: j['jumlah_kegiatan'] as int,
    selesai: j['selesai'] as int,
    pemasukan: j['pemasukan'] as int,
    pengeluaran: j['pengeluaran'] as int,
  );
}
