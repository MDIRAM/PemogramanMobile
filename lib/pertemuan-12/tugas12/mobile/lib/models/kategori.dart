/// Kategori pengeluaran yang dikelola admin lewat dashboard Filament.
class Kategori {
  final int id;
  final String nama;

  const Kategori({required this.id, required this.nama});

  factory Kategori.fromJson(Map<String, dynamic> j) =>
      Kategori(id: j['id'] as int, nama: j['nama'] as String);

  Map<String, Object?> toJson() => {'id': id, 'nama': nama};

  @override
  String toString() => 'Kategori($id, $nama)';
}

/// Kategori bawaan untuk mode lokal SQLite (Pertemuan 7) dan data lama.
/// Id-nya sama dengan data awal migrasi 0003 di backend.
const kategoriBawaan = [
  Kategori(id: 1, nama: 'Makan'),
  Kategori(id: 2, nama: 'Transport'),
  Kategori(id: 3, nama: 'Belajar'),
  Kategori(id: 4, nama: 'Hiburan'),
  Kategori(id: 5, nama: 'Lainnya'),
];

/// Mencari kategori berdasarkan nama. Dipakai saat membaca data SQLite yang
/// masih menyimpan nama kategori, bukan id.
Kategori? kategoriDariNama(String? nama) {
  if (nama == null || nama.isEmpty || nama == '-') return null;
  for (final kategori in kategoriBawaan) {
    if (kategori.nama == nama) return kategori;
  }
  return null;
}
