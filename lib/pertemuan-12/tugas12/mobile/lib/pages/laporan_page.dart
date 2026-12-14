import 'package:flutter/material.dart';

import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../services/laporan_api.dart';
import '../state/sesi.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';
import '../widgets/ringkasan_card.dart';

/// Halaman Laporan. Dua request (harian + rentang 7 hari) berjalan paralel.
class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  DateTime _tanggal = DateTime.now();
  late Future<DataLaporan> _future;
  late final Listenable _sumber;

  @override
  void initState() {
    super.initState();
    _future = _ambil();
    _sumber = Listenable.merge([versiData, pengguna]);
    _sumber.addListener(_dimuatUlang);
  }

  @override
  void dispose() {
    _sumber.removeListener(_dimuatUlang);
    super.dispose();
  }

  void _dimuatUlang() {
    if (mounted) _muat();
  }

  Future<DataLaporan> _ambil() async {
    final basis = _tanggal;
    final awal = DateTime(basis.year, basis.month, basis.day - 6);
    final hasil = await Future.wait<Object>([
      repo.laporanHarian(fmtTanggal(basis)),
      repo.rentang(awal, basis),
    ]);
    final harian = hasil[0] as LaporanHarian;
    final rentang = hasil[1] as List<MapEntry<DateTime, Ringkasan>>;
    // Terbaru di atas, sama seperti pertemuan 7.
    return DataLaporan(
      harian.ringkasan,
      harian.perKategori,
      rentang.reversed.toList(),
    );
  }

  void _muat() {
    if (!mounted) return;
    setState(() {
      _future = _ambil();
    });
  }

  Future<void> _tarikSegarkan() async {
    _muat();
    try {
      await _future;
    } catch (_) {
      // Galat sudah ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _pilihTanggal() async {
    final pilih = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (pilih == null) return;
    setState(() {
      _tanggal = pilih;
      _future = _ambil();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.calendar_today),
          title: Text(formatTanggalPanjang(_tanggal)),
          subtitle: const Text('Ketuk untuk memilih tanggal'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _pilihTanggal,
        ),
        const Divider(height: 1),
        Expanded(
          child: FutureBuilder<DataLaporan>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return GalatView(galat: snapshot.error!, onCobaLagi: _muat);
              }

              final data = snapshot.data!;
              return RefreshIndicator(
                onRefresh: _tarikSegarkan,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    RingkasanCard(
                      ringkasan: data.ringkasan,
                      targetHarian: pengguna.value?.targetHarian,
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        'Pengeluaran per kategori',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (data.perKategori.isEmpty)
                      const ListTile(
                        dense: true,
                        title: Text('Belum ada pengeluaran pada hari ini.'),
                      )
                    else
                      ...data.perKategori.map(
                        (k) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.label_outline, size: 18),
                          title: Text(k.kategori),
                          trailing: Text(formatRupiah(k.total)),
                        ),
                      ),
                    const Divider(),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        '7 hari terakhir',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    ...data.tujuhHari.map(
                      (hari) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.today, size: 18),
                        title: Text(formatTanggalPanjang(hari.key)),
                        subtitle: Text(
                          '${hari.value.selesai}/${hari.value.jumlahKegiatan} selesai',
                        ),
                        trailing: Text(
                          formatRupiah(hari.value.tabungan),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: hari.value.tabungan < 0
                                ? Colors.red
                                : Colors.green,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
