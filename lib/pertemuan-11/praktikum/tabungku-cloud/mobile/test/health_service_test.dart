import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/services/health_service.dart';

void main() {
  test('cekServer membaca status dan waktu server', () async {
    final client = MockClient((req) async {
      expect(req.url.path, '/health');
      return http.Response(
        jsonEncode({'status': 'ok', 'waktu_server': '2026-10-06T08:00:00'}),
        200,
      );
    });

    final status = await cekServer(client: client);

    expect(status.status, 'ok');
    expect(status.waktuServer, '2026-10-06T08:00:00');
  });
}
