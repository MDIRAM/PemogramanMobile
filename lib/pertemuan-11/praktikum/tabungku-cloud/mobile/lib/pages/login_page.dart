import 'package:flutter/material.dart';

import '../services/api_exception.dart';
import '../services/auth_api.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthApi();

  bool _samar = true;
  bool _memuat = false;
  String? _galat;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _auth.close();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      // simpanSesi() mengubah pengguna.value, sehingga rute '/' otomatis
      // berpindah ke ShellPage.
      await _auth.masuk(_email.text.trim(), _password.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } catch (_) {
      if (mounted) {
        setState(() => _galat = 'Tidak dapat menghubungi server');
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.savings_outlined,
                      size: 64,
                      color: Color(0xFF102a43),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'TabungKu',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Masuk untuk melanjutkan',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Colors.grey),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final nilai = v?.trim() ?? '';
                        if (nilai.isEmpty) return 'Email wajib diisi';
                        if (!nilai.contains('@')) return 'Email tidak valid';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      obscureText: _samar,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: _samar
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          icon: Icon(
                            _samar
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () =>
                              setState(() => _samar = !_samar),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
                      onFieldSubmitted: (_) => _masuk(),
                    ),
                    if (_galat != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _galat!,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _memuat ? null : _masuk,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: _memuat
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Masuk'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _memuat
                          ? null
                          : () => Navigator.pushNamed(context, '/daftar'),
                      child: const Text('Belum punya akun? Daftar'),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/status'),
                      icon: const Icon(Icons.cloud_outlined, size: 18),
                      label: const Text('Status server'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
