import 'package:home_widget/home_widget.dart';
import 'package:flutter/foundation.dart';

class WidgetService {
  // ═══════════════════════════════════════════
  //              KEYS (SharedPrefs)
  // ═══════════════════════════════════════════
  static const String _keyLocation = 'widget_location';
  static const String _keyDate = 'widget_date';
  static const String _keySubuh = 'time_subuh';
  static const String _keySyuruq = 'time_syuruq';
  static const String _keyDuha = 'time_duha';
  static const String _keyZuhur = 'time_zuhur';
  static const String _keyAsar = 'time_asar';
  static const String _keyMagrib = 'time_magrib';
  static const String _keyIsya = 'time_isya';
  static const String _keyAkhirIsya = 'time_akhir_isya';
  static const String _keyActivePrayer = 'active_prayer'; // ✅ wajib ada

  // ═══════════════════════════════════════════
  //         TENTUKAN WAKTU SALAT AKTIF
  // ═══════════════════════════════════════════

  static String getActivePrayer(
    DateTime now, // ✅ Pastikan ini dalam UTC
    Map<String, DateTime> times,
  ) {
    const order = [
      'subuh',
      'syuruq',
      'duha',
      'zuhur',
      'asar',
      'magrib',
      'isya',
      'akhir_isya',
    ];

    String active = '';

    for (final key in order) {
      final prayerTime = times[key];
      if (prayerTime != null) {
        // ✅ FIX: Gunakan isBefore atau sama dengan (toleransi 1 detik)
        if (now.isAfter(prayerTime) ||
            now.difference(prayerTime).inSeconds.abs() <= 1) {
          active = key;
        }
      }
    }

    return active;
  }

  // ═══════════════════════════════════════════
  //            UPDATE WIDGET ANDROID
  // ═══════════════════════════════════════════
  static Future<void> updateWidget({
    required String location,
    required String date,
    required String subuh,
    required String syuruq,
    required String duha,
    required String zuhur,
    required String asar,
    required String magrib,
    required String isya,
    required String akhirIsya,
    String activePrayer = '',
  }) async {
    try {
      await HomeWidget.saveWidgetData<String>(_keyLocation, location);
      await HomeWidget.saveWidgetData<String>(_keyDate, date);
      await HomeWidget.saveWidgetData<String>(_keySubuh, subuh);
      await HomeWidget.saveWidgetData<String>(_keySyuruq, syuruq);
      await HomeWidget.saveWidgetData<String>(_keyDuha, duha);
      await HomeWidget.saveWidgetData<String>(_keyZuhur, zuhur);
      await HomeWidget.saveWidgetData<String>(_keyAsar, asar);
      await HomeWidget.saveWidgetData<String>(_keyMagrib, magrib);
      await HomeWidget.saveWidgetData<String>(_keyIsya, isya);
      await HomeWidget.saveWidgetData<String>(_keyAkhirIsya, akhirIsya);
      await HomeWidget.saveWidgetData<String>(
          _keyActivePrayer, activePrayer); // ✅

      await HomeWidget.updateWidget(
        name: 'PersisWidgetProvider',
        androidName: 'PersisWidgetProvider',
      );
    } catch (e) {
      debugPrint('[WidgetService] Error update widget: $e');
    }
  }
}
