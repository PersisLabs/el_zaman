import 'package:flutter/foundation.dart';

import 'notification_service.dart';
import '../utils/prayer_notification_constants.dart';

/// Menjadwalkan notifikasi adzan/silent untuk semua waktu salat hari ini.
/// Dipanggil dari DisplayPage setelah [waktuSalat] selesai dihitung —
/// bukan dari header_card.dart (PERSIS TIMES) karena el-Zaman tidak
/// pernah melewati alur home_page.
///
/// [waktuSalat] format: [{'nama': 'Subuh', 'jam': '04:30'}, ...]
Future<void> schedulePrayerNotifications({
  required List<Map<String, dynamic>> waktuSalat,
  required NotificationService notifService,
  required bool notifikasiEnabled,

  /// false → waktu azan dijadwalkan sebagai notifikasi senyap (dipakai
  /// bila suara azan sudah diputar langsung oleh layar display).
  bool adzanBersuara = true,
}) async {
  if (waktuSalat.isEmpty || !notifikasiEnabled) return;

  try {
    final now = DateTime.now();
    final futures = <Future<void>>[];

    for (final waktu in waktuSalat) {
      final nama = waktu['nama'] as String;
      final jamStr = waktu['jam'] as String;
      if (!jamStr.contains(':')) continue;

      final parts = jamStr.split(':');
      var scheduleTime = DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      if (scheduleTime.isBefore(now)) {
        scheduleTime = scheduleTime.add(const Duration(days: 1));
      }

      final id = PrayerNotificationConstants.prayerIds[nama] ?? 99;

      if (adzanBersuara &&
          PrayerNotificationConstants.adzanPrayers.contains(nama)) {
        futures.add(notifService.scheduleAdzan(
          id: id,
          namaWaktu: nama,
          waktu: scheduleTime,
        ));
      } else {
        futures.add(notifService.scheduleSilent(
          id: id,
          namaWaktu: nama,
          waktu: scheduleTime,
          pesan: 'Telah masuk waktu $nama',
        ));
      }
    }

    await Future.wait(futures, eagerError: false);
    debugPrint('✅ [NOTIF] Semua notifikasi salat berhasil dijadwalkan');
  } catch (e, stack) {
    debugPrint('❌ [NOTIF] Error scheduling notifications: $e\n$stack');
  }
}
