// Smoke test el-Zaman: aplikasi ter-build dengan provider yang sama seperti
// di main(), menampilkan splash, lalu berpindah ke halaman pengaturan awal.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:el_zaman/main.dart';
import 'package:el_zaman/pages/display/display_settings_grid.dart';
import 'package:el_zaman/pages/splash_page.dart';
import 'package:el_zaman/providers/location_provider.dart';
import 'package:el_zaman/providers/navigation_provider.dart';
import 'package:el_zaman/providers/settings_provider.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Aplikasi tampil: splash lalu halaman pengaturan awal',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final settings = SettingsProvider();
    await settings.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsProvider>.value(value: settings),
          ChangeNotifierProvider(create: (_) => LocationProvider()),
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ],
        child: const ElZamanApp(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(SplashPage), findsOneWidget);

    // Lewati animasi splash (± 3 detik) beserta transisi keluarnya.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.byType(DisplaySettingsGridPage), findsOneWidget);
    expect(find.text('Tampilan'), findsOneWidget);
    expect(find.text('Lokasi'), findsOneWidget);
  });
}
