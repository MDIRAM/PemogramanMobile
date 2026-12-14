import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/health_service.dart';

class StatusServerPage extends StatefulWidget {
  const StatusServerPage({super.key});

  @override
  State<StatusServerPage> createState() => _StatusServerPageState();
}

class _StatusServerPageState extends State<StatusServerPage> {
  late Future<StatusServer> _future;

  @override
  void initState() {
    super.initState();
    _future = cekServer();
  }

  void _periksaLagi() => setState(() => _future = cekServer());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Status Server')),
      body: FutureBuilder<StatusServer>(
        future: _future,
        builder: (context, snapshot) {
          final sukses = snapshot.hasData;
          final gagal = snapshot.hasError;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const CircularProgressIndicator()
                  else
                    Icon(
                      sukses ? Icons.check_circle : Icons.error,
                      color: sukses ? Colors.green : Colors.red,
                      size: 64,
                    ),
                  const SizedBox(height: 16),
                  Text(
                    snapshot.connectionState == ConnectionState.waiting
                        ? 'Memeriksa server...'
                        : sukses
                        ? 'Server terhubung'
                        : 'Server tidak dapat dihubungi',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  SelectableText('API: $apiUrl'),
                  if (sukses) ...[
                    const SizedBox(height: 8),
                    Text('Waktu server: ${snapshot.data!.waktuServer}'),
                    Text(
                      'Latensi: ${snapshot.data!.latensi.inMilliseconds} ms',
                    ),
                  ],
                  if (gagal) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _periksaLagi,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Periksa lagi'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
