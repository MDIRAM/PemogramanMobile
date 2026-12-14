class Pengguna {
  final int id;
  final String nama;
  final String email;
  final int targetHarian;

  const Pengguna({
    required this.id,
    required this.nama,
    required this.email,
    this.targetHarian = 20000,
  });

  factory Pengguna.fromJson(Map<String, dynamic> j) => Pengguna(
    id: j['id'] as int,
    nama: j['nama'] as String,
    email: j['email'] as String,
    targetHarian: (j['target_harian'] as int?) ?? 20000,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'nama': nama,
    'email': email,
    'target_harian': targetHarian,
  };

  /// Dipakai di AppBar halaman Hari Ini (Latihan 4).
  String get inisial {
    final bagian = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (bagian.isEmpty) return '?';
    if (bagian.length == 1) {
      return bagian.first.substring(0, 1).toUpperCase();
    }
    return (bagian.first.substring(0, 1) + bagian.last.substring(0, 1))
        .toUpperCase();
  }
}
