import 'package:flutter/material.dart';

import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';

const daftarKategoriPengeluaran = [
  'Makan',
  'Transport',
  'Belajar',
  'Hiburan',
  'Lainnya',
];

/// Form tambah/ubah kegiatan. Bila simpan gagal, form tetap terbuka agar
/// isian pengguna tidak hilang.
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
  late String _kategori;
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
    _kategori = k?.kategori ?? daftarKategoriPengeluaran.first;
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _nominalCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_menyimpan) return;
    if (!_formKey.currentState!.validate()) return;

    final k = Kegiatan(
      id: widget.kegiatan?.id,
      judul: _judulCtrl.text.trim(),
      tanggal: widget.kegiatan?.tanggal ?? fmtTanggal(DateTime.now()),
      selesai: widget.kegiatan?.selesai ?? false,
      tipe: _tipe,
      nominal: _tipe == Tipe.tanpa ? 0 : int.parse(_nominalCtrl.text),
      kategori: _tipe == Tipe.pengeluaran
          ? _kategori
          : (_tipe == Tipe.pemasukan ? '-' : '-'),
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
              onChanged: (v) => setState(() => _tipe = v!),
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
              DropdownButtonFormField<String>(
                initialValue: _kategori,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(),
                ),
                items: daftarKategoriPengeluaran
                    .map(
                      (k) => DropdownMenuItem(value: k, child: Text(k)),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _kategori = v!),
              ),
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
