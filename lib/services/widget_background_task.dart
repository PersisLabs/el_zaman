import 'package:workmanager/workmanager.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:persis_times/persis_times.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import 'widget_service.dart';
import '../utils/islamic_constants.dart';

const String widgetUpdateTask = 'widget_update_task';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    debugPrint('[Background] Running task: $task');

    if (task == widgetUpdateTask) {
      await _updateWidgetBackground();
    }

    return Future.value(true);
  });
}

Future<void> _updateWidgetBackground() async {
  try {
    await _logToFile('🔄 [Background] Widget update started');

    final prefs = await SharedPreferences.getInstance();

    // ✅ FIX: Prioritaskan effective_* yang disimpan main app
    final lat = prefs.getDouble('effective_latitude') ??
        prefs.getDouble('manualLatitude') ??
        prefs.getDouble('gpsLatitude') ??
        -6.2088;
    final lon = prefs.getDouble('effective_longitude') ??
        prefs.getDouble('manualLongitude') ??
        prefs.getDouble('gpsLongitude') ??
        106.8456;
    final elev = prefs.getDouble('effective_elevation') ??
        prefs.getDouble('manualElevation') ??
        prefs.getDouble('gpsElevation') ??
        0;

    // ✅ FIX: effective_timezone sudah include DST, tidak perlu kalkulasi ulang
    final effectiveTz = prefs.getDouble('effective_timezone') ??
        (prefs.getDouble('manualTimezoneOffset') ??
            prefs.getDouble('apiTimezoneOffset') ??
            7.0);

    // ✅ FIX: Nama lokasi dari effective_location_name
    String filterLocationName(String? name) {
      if (name == null || name.isEmpty) return '-';
      if (name == 'Menunggu GPS...') return '-';
      return name;
    }

// Ganti baris locationName dengan ini:
    final locationName = filterLocationName(
      prefs.getString('effective_location_name') ??
          prefs.getString('manualLocationName') ??
          prefs.getString('gpsLocationName'),
    );

    // Load settings
    final versiSalat = prefs.getString('versiSalat') ?? 'Persatuan Islam';
    final useElevCorrection = prefs.getBool('useElevationCorrection') ?? false;

    // Load ihtiyath
    final ihtiyath = {
      'Subuh': prefs.getInt('ihtiyath_Subuh') ?? 2,
      'Syuruq': prefs.getInt('ihtiyath_Syuruq') ?? -2,
      'Zuhur': prefs.getInt('ihtiyath_Zuhur') ?? 2,
      'Asar': prefs.getInt('ihtiyath_Asar') ?? 2,
      'Magrib': prefs.getInt('ihtiyath_Magrib') ?? 2,
      'Isya': prefs.getInt('ihtiyath_Isya') ?? 2,
    };

    await _logToFile(
        '📍 Coords: $lat,$lon | TZ: $effectiveTz | Method: $versiSalat | Loc: $locationName');

    // Mapping versi salat ke PrayerMethod
    PrayerMethod method;
    switch (versiSalat) {
      case 'Persatuan Islam':
        method = PrayerMethod.persatuanIslam;
        break;
      case 'Kemenag RI':
        method = PrayerMethod.kemenagRI;
        break;
      case 'Nahdlatul Ulama':
        method = PrayerMethod.nahdlatulUlama;
        break;
      case 'Muhammadiyah':
        method = PrayerMethod.muhammadiyah;
        break;
      case 'Egyptian General Authority of Survey':
        method = PrayerMethod.egyptianGeneralAuthority;
        break;
      case 'Islamic Society of North America':
        method = PrayerMethod.islamicSocietyNorthAmerica;
        break;
      case 'Muslim World League':
        method = PrayerMethod.muslimWorldLeague;
        break;
      case 'University of Islamic Science, Karachi':
        method = PrayerMethod.universityIslamicScienceKarachi;
        break;
      case 'Custom':
        final subuhAngle = prefs.getDouble('customSubuhAngle') ?? -20.0;
        final isyaAngle = prefs.getDouble('customIsyaAngle') ?? -18.0;
        method = PrayerMethod.custom('Kriteria User', subuhAngle, isyaAngle);
        break;
      default:
        method = PrayerMethod.persatuanIslam;
    }

    final now = DateTime.now();
    final ss = SalatService();
    final mf = MathFunction();

    final result = ss.waktuSalatHarian(
      tglM: now.day,
      blnM: now.month,
      thnM: now.year,
      gLon: lon,
      gLat: lat,
      elev: useElevCorrection ? elev : 0,
      tmZn: effectiveTz, // ✅ Langsung pakai effectiveTz (sudah include DST)
      prayerMethod: method,
      ihtySubuh: ihtiyath['Subuh'],
      ihtySyuruk: ihtiyath['Syuruq'],
      ihtyZuhur: ihtiyath['Zuhur'],
      ihtyAsar: ihtiyath['Asar'],
      ihtyMagrib: ihtiyath['Magrib'],
      ihtyIsya: ihtiyath['Isya'],
    );

    // Helper format STANDAR
    String fmt(dynamic v) {
      if (v?.isNormal != true) return v?.status?.label ?? '--:--';
      return mf.dhhm(v.time as double,
          optResult: 'HH:MM', posNegSign: '', minDecPlaces: 0);
    }

    // Helper format KHUSUS Nisfu Lail
    String fmtNisfuLail(dynamic v) {
      if (v?.isNormal != true) return v?.status?.label ?? '--:--';
      final timeVal = (v.time as double) % 24;
      return mf.dhhm(timeVal,
          optResult: 'HH:MM', posNegSign: '', minDecPlaces: 0);
    }

    // Tentukan active prayer
    final prayerTimes = <String, DateTime>{};
    final names = [
      'subuh',
      'syuruq',
      'duha',
      'zuhur',
      'asar',
      'magrib',
      'isya',
      'akhir_isya',
    ];

    for (final name in names) {
      final value = _getSalatValue(result, name);

      if (value?.isNormal == true && value?.time != null) {
        final timeVal = value!.time as double;
        final hours = timeVal.floor();
        final minutes = ((timeVal - hours) * 60).round();

        int dayOffset = 0;
        int adjustedHours = hours;

        if (adjustedHours >= 24) {
          dayOffset = 1;
          adjustedHours = adjustedHours % 24;
        } else if (adjustedHours < 0) {
          dayOffset = -1;
          adjustedHours = 24 + adjustedHours;
        }

        // ✅ Konversi ke UTC untuk perbandingan konsisten
        final prayerDateTime = DateTime(
          now.year,
          now.month,
          now.day + dayOffset,
          adjustedHours,
          minutes,
        ).toUtc();

        prayerTimes[name] = prayerDateTime;
        await _logToFile('⏰ $name: ${prayerTimes[name]} (raw: $timeVal)');
      } else {
        await _logToFile('⚠️ $name: invalid/abnormal value');
      }
    }

    // ✅ Gunakan UTC untuk 'now' agar konsisten dengan prayerTimes
    final nowUtc = now.toUtc();
    final activePrayer = WidgetService.getActivePrayer(nowUtc, prayerTimes);

    await _logToFile('🎯 Active prayer: $activePrayer | Now (UTC): $nowUtc');

    // Hitung tanggal Hijriyah
    final cs = CalendarService();
    final rawHijriyah =
        cs.serviceKalenderHijriahMABIMS(now.day, now.month, now.year);
    final parts = rawHijriyah.split('|');
    final tanggalHijriyah = parts.length > 1 ? parts[1].trim() : rawHijriyah;

    final formattedDate =
        '${IslamicConstants.namaHari[now.weekday - 1]}, $tanggalHijriyah | '
        '${now.day} ${IslamicConstants.namaBulan[now.month - 1]} ${now.year} M';

    // ✅ FIX: Pakai locationName yang sudah benar
    await WidgetService.updateWidget(
      location: locationName,
      date: formattedDate,
      subuh: fmt(result.subuh),
      syuruq: fmt(result.syuruk),
      duha: fmt(result.duha),
      zuhur: fmt(result.zuhur),
      asar: fmt(result.asar),
      magrib: fmt(result.magrib),
      isya: fmt(result.isya),
      akhirIsya: fmtNisfuLail(result.nisfuLail),
      activePrayer: activePrayer,
    );

    await _logToFile('✅ Widget updated successfully | Location: $locationName');
  } catch (e, stack) {
    final errorMsg = '[Background] Error updating widget: $e\n$stack';
    debugPrint(errorMsg);
    await _logToFile('❌ $errorMsg');
  }
}

Future<void> _logToFile(String message) async {
  try {
    final directory = await getApplicationDocumentsDirectory();
    final logFile = File('${directory.path}/widget_background.log');

    await directory.create(recursive: true);

    final timestamp = DateTime.now().toIso8601String();
    await logFile.writeAsString(
      '[$timestamp] $message\n',
      mode: FileMode.append,
    );
  } catch (_) {
    // Silent fail
  }
}

dynamic _getSalatValue(dynamic result, String name) {
  switch (name) {
    case 'subuh':
      return result?.subuh;
    case 'syuruq':
      return result?.syuruk;
    case 'duha':
      return result?.duha;
    case 'zuhur':
      return result?.zuhur;
    case 'asar':
      return result?.asar;
    case 'magrib':
      return result?.magrib;
    case 'isya':
      return result?.isya;
    case 'akhir_isya':
      return result?.nisfuLail;
    default:
      return null;
  }
}
