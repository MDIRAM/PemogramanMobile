import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tabungku_layout/main.dart';

void main() {
  testWidgets('Ringkasan tabungan tampil tanpa overflow di ponsel dan tablet', (
    tester,
  ) async {
    for (final size in [const Size(360, 800), const Size(800, 1100)]) {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;

      await tester.pumpWidget(const TabungKuApp());
      await tester.pumpAndSettle();

      expect(find.text('Ringkasan Tabungan'), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);
      expect(find.text('Dana Liburan'), findsOneWidget);
      expect(find.text('Rp 2.450.000'), findsOneWidget);
      expect(find.text('Target Rp 5.000.000'), findsOneWidget);
      expect(find.text('Menabung'), findsOneWidget);
      expect(find.text('Tarik'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Belanja bulanan'), findsOneWidget);
      final exception = tester.takeException();
      expect(exception, isNull, reason: 'Ukuran layar: $size');
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
