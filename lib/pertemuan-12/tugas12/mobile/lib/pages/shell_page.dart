import 'package:flutter/material.dart';

import '../models/pengguna.dart';
import '../services/cache_client.dart';
import '../state/sesi.dart';
import '../utils/format.dart';
import 'beranda_page.dart';
import 'laporan_page.dart';
import 'pengaturan_page.dart';

class ShellPage extends StatefulWidget {
  const ShellPage({super.key});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const BerandaPage(),
      const LaporanPage(),
      const PengaturanPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('TabungKu'),
        actions: [
          ValueListenableBuilder<Pengguna?>(
            valueListenable: pengguna,
            builder: (context, p, _) {
              if (p == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Tooltip(
                  message: '${p.nama} (${p.email})',
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFF102a43),
                    child: Text(
                      p.inisial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Tugas (b): banner mode offline di atas seluruh halaman.
          ValueListenableBuilder<DateTime?>(
            valueListenable: statusOffline,
            builder: (context, waktu, _) {
              if (waktu == null) return const SizedBox.shrink();
              return MaterialBanner(
                backgroundColor: const Color(0xFFFFF3CD),
                leading: const Icon(Icons.cloud_off, color: Color(0xFF8A6D3B)),
                content: Text(
                  'Offline: menampilkan data tersimpan '
                  '(terakhir diperbarui pukul ${formatJam(waktu)}).',
                  style: const TextStyle(color: Color(0xFF8A6D3B)),
                ),
                actions: [
                  TextButton(
                    onPressed: () => statusOffline.value = null,
                    child: const Text('Tutup'),
                  ),
                ],
              );
            },
          ),
          Expanded(child: IndexedStack(index: _index, children: pages)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (idx) => setState(() => _index = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today), label: 'Hari Ini'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Laporan'),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
