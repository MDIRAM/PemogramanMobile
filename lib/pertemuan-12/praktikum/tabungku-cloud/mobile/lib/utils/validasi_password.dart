/// Aturan password sama dengan backend (Pydantic) pada Latihan 3:
/// minimal 8 karakter, mengandung satu huruf dan satu angka.
String? validasiPassword(String? nilai) {
  final v = nilai ?? '';
  if (v.length < 8) return 'Minimal 8 karakter';
  if (!v.contains(RegExp(r'[A-Za-z]'))) {
    return 'Harus mengandung minimal satu huruf';
  }
  if (!v.contains(RegExp(r'[0-9]'))) {
    return 'Harus mengandung minimal satu angka';
  }
  return null;
}
