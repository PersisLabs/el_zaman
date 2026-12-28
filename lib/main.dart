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
            return Directionality(
              textDirection: TextDirection.ltr,
              child: child!,
            );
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
