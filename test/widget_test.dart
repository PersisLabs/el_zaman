// Basic smoke test untuk el-Zaman.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:el_zaman/main.dart';

void main() {
  testWidgets('App builds without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const ElZamanApp());
    // Smoke test: pastikan widget tree ter-build tanpa exception.
    expect(find.byType(MaterialApp), findsWidgets);
  });
}
