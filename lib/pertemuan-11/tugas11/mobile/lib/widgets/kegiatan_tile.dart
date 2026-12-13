import 'package:flutter/material.dart';

import '../models/kegiatan.dart';
import '../utils/format.dart';

/// Satu baris daftar kegiatan di halaman Hari Ini.
class KegiatanTile extends StatelessWidget {
  final Kegiatan kegiatan;
  final VoidCallback? onToggle;
  final VoidCallback? onDelete;

  const KegiatanTile({
    super.key,
    required this.kegiatan,
    this.onToggle,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Checkbox(
        value: kegiatan.selesai,
        onChanged: onToggle == null ? null : (_) => onToggle!(),
      ),
      title: Text(
        kegiatan.judul,
        style: TextStyle(
          decoration: kegiatan.selesai ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Text(
        '${kegiatan.tipe.name.toUpperCase()}'
        '${kegiatan.tipe == Tipe.tanpa ? '' : ' - ${kegiatan.kategori} - ${formatRupiah(kegiatan.nominal)}'}',
      ),
      trailing: IconButton(
        tooltip: 'Hapus',
        icon: const Icon(Icons.delete_outline),
        onPressed: onDelete,
      ),
    );
  }
}
