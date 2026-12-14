import 'package:flutter/material.dart';

import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../state/sesi.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';
import '../widgets/kegiatan_tile.dart';
import '../widgets/ringkasan_card.dart';
import 'form_kegiatan_page.dart';

/// Halaman Hari Ini. Tidak lagi memanggil DbHelper langsung; semua data
/// diambil melalui [repo].
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  late Future<DataHari> _future;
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

  Future<DataHari> _ambil() async {
    final tanggal = fmtTanggal(DateTime.now());
    // Dua request dikirim bersamaan, bukan berurutan.
    final hasil = await Future.wait<Object>([
      repo.pada(tanggal),
      repo.ringkasan(tanggal),
    ]);
    return DataHari(hasil[0] as List<Kegiatan>, hasil[1] as Ringkasan);
  }

  void _muat() {
    if (!mounted) return;
    setState(() {
      _future = _ambil();
    });
  }

  /// Untuk RefreshIndicator: indikator berputar sampai data baru tiba.
  Future<void> _tarikSegarkan() async {
    _muat();
    try {
      await _future;
    } catch (_) {
      // Galat sudah ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _jalankan(Future<void> Function() aksi) async {
    try {
      await aksi();
    } catch (e) {
      if (mounted) tampilkanGalat(context, e);
    }
  }

  Future<void> _hapus(Kegiatan k) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kegiatan?'),
        content: Text('"${k.judul}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya == true) await _jalankan(() => repo.hapus(k.id!));
  }

  @override
  Widget build(BuildContext context) {
    final target = pengguna.value?.targetHarian;
    return Scaffold(
      body: FutureBuilder<DataHari>(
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
              // Agar tetap bisa ditarik walau isinya sedikit.
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                RingkasanCard(ringkasan: data.ringkasan, targetHarian: target),
                if (data.kegiatan.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                    child: Column(
                      children: [
                        Icon(Icons.inbox_outlined, size: 56, color: Colors.grey),
                        SizedBox(height: 12),
                        Text(
                          'Belum ada kegiatan hari ini.\nTekan + untuk menambah.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  ...data.kegiatan.map(
                    (k) => KegiatanTile(
                      kegiatan: k,
                      onToggle: () =>
                          _jalankan(() => repo.setSelesai(k, !k.selesai)),
                      onDelete: () => _hapus(k),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FormKegiatanPage()),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}
