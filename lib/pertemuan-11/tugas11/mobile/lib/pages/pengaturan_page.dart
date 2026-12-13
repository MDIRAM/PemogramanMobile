import 'package:flutter/material.dart';

import '../models/pengguna.dart';
import '../services/auth_api.dart';
import '../state/sesi.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';

/// Pengaturan akun. Tugas (a): target harian disimpan di server melalui
/// PATCH /users/me, bukan lagi di SharedPreferences perangkat.
class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key});

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  final _auth = AuthApi();
  static const _maksTarget = 500000;
  static const _langkah = 5000;

  int _target = 20000;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _target = pengguna.value?.targetHarian ?? _target;
    pengguna.addListener(_sinkronTarget);
  }

  @override
  void dispose() {
    pengguna.removeListener(_sinkronTarget);
    _auth.close();
    super.dispose();
  }

  void _sinkronTarget() {
    final p = pengguna.value;
    if (p == null || !mounted) return;
    setState(() => _target = p.targetHarian.clamp(0, _maksTarget));
  }

  Future<void> _simpanTarget(int target) async {
    final lama = pengguna.value?.targetHarian;
    if (lama == null || target == lama) return;
    setState(() => _menyimpan = true);
    try {
      await _auth.ubahTarget(target);
    } catch (e) {
      // Gagal: kembalikan slider ke nilai server dan beri tahu pengguna.
      if (mounted) {
        setState(() => _target = lama);
        tampilkanGalat(context, e);
      }
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  Future<void> _keluar() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Token dan cache offline akan dihapus dari perangkat. Kamu perlu '
          'login lagi untuk membuka TabungKu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya == true) await hapusSesi();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Pengguna?>(
      valueListenable: pengguna,
      builder: (context, p, _) {
        return ListView(
          children: [
            if (p != null)
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: const Color(0xFF102a43),
                            child: Text(
                              p.inisial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.nama,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  p.email,
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Text('Target harian'),
                          const Spacer(),
                          Text(
                            formatRupiah(_target),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (_menyimpan) ...[
                            const SizedBox(width: 8),
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ],
                        ],
                      ),
                      Slider(
                        value: _target.toDouble().clamp(0, _maksTarget.toDouble()),
                        max: _maksTarget.toDouble(),
                        divisions: _maksTarget ~/ _langkah,
                        label: formatRupiah(_target),
                        onChanged: _menyimpan
                            ? null
                            : (v) => setState(
                                () => _target =
                                    (v / _langkah).round() * _langkah,
                              ),
                        onChangeEnd: _menyimpan
                            ? null
                            : (v) => _simpanTarget(
                                (v / _langkah).round() * _langkah,
                              ),
                      ),
                      const Text(
                        'Target disimpan di akun, sehingga sama di semua '
                        'perangkat.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          onPressed: _keluar,
                          icon: const Icon(Icons.logout, size: 18),
                          label: const Text('Keluar'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ListTile(
              leading: const Icon(Icons.cloud_done_outlined),
              title: const Text('Status server'),
              subtitle: const Text('Periksa koneksi ke TabungKu API'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pushNamed(context, '/status'),
            ),
          ],
        );
      },
    );
  }
}
