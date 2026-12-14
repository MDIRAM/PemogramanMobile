import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'models/pengguna.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/shell_page.dart';
import 'pages/status_server_page.dart';
import 'state/sesi.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await muatSesi();
  runApp(const TabungKuApp());
}

class TabungKuApp extends StatelessWidget {
  const TabungKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TabungKu',
      home: ValueListenableBuilder<Pengguna?>(
        valueListenable: pengguna,
        builder: (context, p, _) =>
            p == null ? const LoginPage() : const ShellPage(),
      ),
      routes: {
        '/daftar': (context) => const RegisterPage(),
        '/status': (context) => const StatusServerPage(),
      },
    );
  }
}
