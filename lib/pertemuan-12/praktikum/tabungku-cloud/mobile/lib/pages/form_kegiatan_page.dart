import 'package:flutter/material.dart';

import '../data/kegiatan_repository.dart';
import '../models/kategori.dart';
import '../models/kegiatan.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';

/// Form tambah/ubah kegiatan. Bila simpan gagal, form tetap terbuka agar
/// isian pengguna tidak hilang. Chip kategori dimuat dari server sehingga
/// kategori baru/nonaktif yang diatur admin langsung terlihat di sini.
class FormKegiatanPage extends StatefulWidget {
  final Kegiatan? kegiatan;

  const FormKegiatanPage({super.key, this.kegiatan});

  @override
  State<FormKegiatanPage> createState() => _FormKegiatanPageState();
}

class _FormKegiatanPageState extends State<FormKegiatanPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulCtrl;
  late final TextEditingController _nominalCtrl;
  late Tipe _tipe;
  Kategori? _kategori;
  late Future<List<Kategori>> _daftarKategori;
  String? _galatKategori;
  bool _menyimpan = false;

  bool get _ubah => widget.kegiatan != null;

  @override
  void initState() {
    super.initState();
    final k = widget.kegiatan;
    _judulCtrl = TextEditingController(text: k?.judul ?? '');
    _nominalCtrl = TextEditingController(
      text: k == null || k.nominal == 0 ? '' : '${k.nominal}',
    );
    _tipe = k?.tipe ?? Tipe.tanpa;
    // Kategori kegiatan lama dipakai sebagai pilihan awal; bila sudah
    // dinonaktifkan admin, chip-nya tetap ditambahkan di FutureBuilder.
    _kategori = (k != null && k.kategoriId != null && k.kategori != '-')
        ? Kategori(id: k.kategoriId!, nama: k.kategori)
        : null;
    _daftarKategori = repo.daftarKategori();
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _nominalCtrl.dispose();
    super.dispose();
  }

  void _muatKategori() {
    setState(() => _daftarKategori = repo.daftarKategori());
  }

  Future<void> _simpan() async {
    if (_menyimpan) return;
    if (!_formKey.currentState!.validate()) return;
    if (_tipe == Tipe.pengeluaran && _kategori == null) {
      // ChoiceChip bukan FormField, jadi validasi kategori dilakukan di sini.
      setState(() => _galatKategori = 'Pilih kategori pengeluaran');
      return;
    }

    final k = Kegiatan(
      id: widget.kegiatan?.id,
      judul: _judulCtrl.text.trim(),
      tanggal: widget.kegiatan?.tanggal ?? fmtTanggal(DateTime.now()),
      selesai: widget.kegiatan?.selesai ?? false,
      tipe: _tipe,
      nominal: _tipe == Tipe.tanpa ? 0 : int.parse(_nominalCtrl.text),
      kategoriId: _tipe == Tipe.pengeluaran ? _kategori!.id : null,
      kategori: _tipe == Tipe.pengeluaran ? _kategori!.nama : '-',
    );

    setState(() => _menyimpan = true);
    try {
      if (_ubah) {
        await repo.ubah(k);
      } else {
        await repo.tambah(k);
      }
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      // Form tetap terbuka agar isian tidak hilang.
      if (mounted) tampilkanGalat(context, e);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  /// Chip kategori dibangun dari data server. Kategori lama yang sudah
  /// dinonaktifkan tetap ditampilkan agar kegiatan lama dapat disimpan ulang.
  Widget _pilihKategori() {
    return FutureBuilder<List<Kategori>>(
      future: _daftarKategori,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton.icon(
            onPressed: _muatKategori,
            icon: const Icon(Icons.refresh),
            label: const Text('Gagal memuat kategori. Coba lagi'),
          );
        }
        if (!snapshot.hasData) return const LinearProgressIndicator();
        final daftar = [...snapshot.data!];
        final dipilih = _kategori;
        if (dipilih != null && !daftar.any((c) => c.id == dipilih.id)) {
          daftar.add(dipilih);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kategori',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final c in daftar)
                  ChoiceChip(
                    label: Text(c.nama),
                    selected: _kategori?.id == c.id,
                    onSelected: (_) => setState(() {
                      _kategori = c;
                      _galatKategori = null;
                    }),
                  ),
              ],
            ),
            if (_galatKategori != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _galatKategori!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final perluNominal = _tipe != Tipe.tanpa;
    return Scaffold(
      appBar: AppBar(
        title: Text(_ubah ? 'Ubah Kegiatan' : 'Tambah Kegiatan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _judulCtrl,
              decoration: const InputDecoration(
                labelText: 'Judul Kegiatan',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Tipe>(
              initialValue: _tipe,
              decoration: const InputDecoration(
                labelText: 'Tipe',
                border: OutlineInputBorder(),
              ),
              items: Tipe.values
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(t.name.toUpperCase()),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() {
                _tipe = v!;
                if (_tipe != Tipe.pengeluaran) _galatKategori = null;
              }),
            ),
            if (perluNominal) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _nominalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = int.tryParse(v ?? '') ?? 0;
                  return n <= 0 ? 'Nominal tidak valid' : null;
                },
              ),
            ],
            if (_tipe == Tipe.pengeluaran) ...[
              const SizedBox(height: 12),
              _pilihKategori(),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _simpan,
              icon: _menyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
