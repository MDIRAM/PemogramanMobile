import 'package:flutter/material.dart';

import '../models/kegiatan.dart';
import '../utils/format.dart';

/// Kartu ringkasan harian yang dipakai halaman Hari Ini dan Laporan.
class RingkasanCard extends StatelessWidget {
  final Ringkasan ringkasan;
  final int? targetHarian;

  const RingkasanCard({
    super.key,
    required this.ringkasan,
    this.targetHarian,
  });

  @override
  Widget build(BuildContext context) {
    final target = targetHarian;
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'Selesai: ${ringkasan.selesai}/${ringkasan.jumlahKegiatan}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (target != null) ...[
              const SizedBox(height: 6),
              Text(
                'Target harian: ${formatRupiah(target)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                _Angka(
                  label: 'Masuk',
                  nilai: formatRupiah(ringkasan.pemasukan),
                  warna: Colors.green,
                ),
                _Angka(
                  label: 'Keluar',
                  nilai: formatRupiah(ringkasan.pengeluaran),
                  warna: Colors.red,
                ),
                _Angka(
                  label: 'Tabungan',
                  nilai: formatRupiah(ringkasan.tabungan),
                  warna: null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  final String label;
  final String nilai;
  final Color? warna;

  const _Angka({required this.label, required this.nilai, this.warna});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          Text(
            nilai,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: warna,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
