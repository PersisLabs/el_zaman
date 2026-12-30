import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:el_zaman/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';

import 'theme/app_theme.dart';
import 'providers/location_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/navigation_provider.dart';
import 'services/notification_service.dart';
import 'services/widget_background_task.dart';
import 'pages/splash_page.dart';
import 'pages/display/services/remote_config_server.dart';
import 'utils/device_profile.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  await DeviceProfile.init();
  if (DeviceProfile.isTv) {
    // Di Android TV Flutter tetap menganggap mode "sentuh" walau dipakai
    // dengan D-pad, sehingga sorotan fokus disembunyikan dan pengguna
    // remote tidak tahu posisi kursor. Selalu tampilkan sorotan.
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
  }
  await SystemChrome.setPreferredOrientations(
      DeviceProfile.defaultOrientations);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  final settingsProvider = SettingsProvider();
  await settingsProvider.init();

  final notificationService = NotificationService();
  await notificationService.init();

  notificationService.onAdzanNotificationTap = () {
    final context = navigatorKey.currentContext;
    if (context != null) {
      NotificationService.showStopAdzanDialog(
        context,
        onStop: () => notificationService.stopAdzan(),
      );
    }
  };

  try {
    await Workmanager().initialize(
      callbackDispatcher,
    );

    await Workmanager().registerPeriodicTask(
      'widget_update_1',
      widgetUpdateTask,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.notRequired,
      ),
    );
  } catch (e, stack) {
    debugPrint('[Main] Workmanager init failed: $e');
    debugPrint('[Main] Stack trace: $stack');
  }

  // Lokasi dibuat di sini (bukan lazy di provider) supaya panel
  // "Atur dari HP" bisa membaca & mengubahnya sejak awal.
  final locationProvider = LocationProvider();
  final remote = RemoteConfigServer.instance..attachLokasi(locationProvider);
  // Tidak di-await: server HTTP tidak boleh menahan tampilan pertama.
  remote.startIfEnabled();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settingsProvider),
        ChangeNotifierProvider<LocationProvider>.value(value: locationProvider),
        Provider<NotificationService>.value(value: notificationService),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
      ],
      child: const ElZamanApp(),
    ),
  );
}

class ElZamanApp extends StatelessWidget {
  const ElZamanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        final locale = _getLocale(settings.bahasa);

        return MaterialApp(
          title: 'el-Zaman',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.theme,
          navigatorKey: navigatorKey,

          // Localization Configuration
          locale: locale,
          supportedLocales: const [
            Locale('id'), // Indonesia
            Locale('en'), // English
            Locale('ar'), // Arabic
          ],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          // DEFAULT LTR UNTUK SEMUA PAGE
          builder: (context, child) {
            Widget hasil = Directionality(
              textDirection: TextDirection.ltr,
              child: child!,
            );
            if (DeviceProfile.isTv) {
              // Remote TV: atas/bawah SELALU memindahkan fokus, termasuk dari
              // dalam kolom teks (bawaannya dipakai menggerakkan kursor teks,
              // sehingga pengguna remote terjebak di kolom cari). Berada di
              // bawah DefaultTextEditingShortcuts, jadi pemetaan ini menang.
              hasil = Shortcuts(
                shortcuts: const {
                  SingleActivator(LogicalKeyboardKey.arrowUp):
                      DirectionalFocusIntent(TraversalDirection.up,
                          ignoreTextFields: false),
                  SingleActivator(LogicalKeyboardKey.arrowDown):
                      DirectionalFocusIntent(TraversalDirection.down,
                          ignoreTextFields: false),
                },
                child: hasil,
              );
            }
            return hasil;
          },

          home: const SplashPage(),
        );
      },
    );
  }

  /// Helper untuk mapping bahasa ke Locale
  Locale _getLocale(String bahasa) {
    switch (bahasa) {
      case 'Arab':
        return const Locale('ar');
      case 'Inggris':
        return const Locale('en');
      case 'Indonesia':
      default:
        return const Locale('id');
    }
  }
}
