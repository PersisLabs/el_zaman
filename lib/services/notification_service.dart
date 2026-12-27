// lib/services/notification_service.dart
import 'dart:io' show Platform;
import 'package:audioplayers/audioplayers.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:google_fonts/google_fonts.dart';

class NotificationService {
  // ─── Singleton ─────────────────────────────────────────────────────────────
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // ─── Plugins ──────────────────────────────────────────────────────────────
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  // ─── State ─────────────────────────────────────────────────────────────────
  bool _initialized = false;
  bool _soundFileExists = false;
  int? _androidSdkInt;

  // ─── ✅ NOTIFIER untuk UI (popup stop adzan) ───────────────────────────────
  final ValueNotifier<bool> adzanPlayingNotifier = ValueNotifier<bool>(false);

  // ─── ✅ CALLBACK untuk UI ──────────────────────────────────────────────────
  VoidCallback? onAdzanNotificationTap;

  // ─── Constants ─────────────────────────────────────────────────────────────
  static const String _adzanChannelId = 'adzan_channel';
  static const String _adzanChannelName = 'Adzan Notification';
  static const String _adzanChannelDesc =
      'Notifikasi adzan 5 waktu dengan suara';

  static const String _silentChannelId = 'silent_channel';
  static const String _silentChannelName = 'Notifikasi Waktu';
  static const String _silentChannelDesc =
      'Notifikasi tanpa suara untuk Duha, Syuruq, dan Akhir Isya';

  static const String _soundFileName = 'adzan';
  static const int _sdkAndroid12 = 31;
  static const int _sdkAndroid13 = 33;

  // ─── Initialization ────────────────────────────────────────────────────────
  Future<void> init() async {
    if (_initialized) return;

    debugPrint('🔔 [NOTIF] Initializing NotificationService...');

    try {
      // 1. Get Android SDK version early
      if (Platform.isAndroid) {
        _androidSdkInt = await _getAndroidSdkInt();
        debugPrint('🤖 [NOTIF] Android SDK: $_androidSdkInt');
      }

      // 2. Init timezone
      tz_data.initializeTimeZones();
      try {
        final timeZoneName =
            (await FlutterTimezone.getLocalTimezone()).identifier;
        tz.setLocalLocation(tz.getLocation(timeZoneName));
        debugPrint('🌍 [NOTIF] Timezone set: $timeZoneName');
      } catch (e) {
        // Fallback ke system timezone offset
        final offset = DateTime.now().timeZoneOffset.inHours;
        final fallbackTz =
            'UTC${offset >= 0 ? '+' : ''}${offset.toStringAsFixed(0)}';
        tz.setLocalLocation(tz.getLocation(fallbackTz));
        debugPrint('⚠️ [NOTIF] Using fallback timezone: $fallbackTz');
      }

      // 3. Check sound file
      await _checkSoundFile();

      // 4. Initialize plugin
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );
      debugPrint('✅ [NOTIF] Plugin initialized');

      // 5. Create channels & request permissions (Android only)
      if (Platform.isAndroid) {
        await _createChannels();
        await _requestPermissions();
        debugPrint('✅ [NOTIF] Channels created & permissions requested');
      }

      _initialized = true;
      debugPrint('✅ [NOTIF] NotificationService fully initialized');
    } catch (e, stack) {
      debugPrint('❌ [NOTIF] Init failed: $e\n$stack');
      rethrow;
    }
  }

  // ─── Android SDK Version Helper ────────────────────────────────────────────
  Future<int> _getAndroidSdkInt() async {
    if (!Platform.isAndroid) return 0;
    try {
      final androidInfo = await _deviceInfo.androidInfo;
      return androidInfo.version.sdkInt;
    } catch (e) {
      debugPrint('⚠️ [NOTIF] Could not get Android SDK: $e');
      return 0;
    }
  }

  // ✅ Getter (bukan Future) - panggil TANPA await
  bool get _isAndroid12OrHigher =>
      Platform.isAndroid && (_androidSdkInt ?? 0) >= _sdkAndroid12;

  bool get _isAndroid13OrHigher =>
      Platform.isAndroid && (_androidSdkInt ?? 0) >= _sdkAndroid13;

  // ─── Check Sound File ──────────────────────────────────────────────────────
  Future<void> _checkSoundFile() async {
    try {
      final byteData = await rootBundle.load('assets/sounds/adzan.mp3');
      _soundFileExists = byteData.lengthInBytes > 0;
      debugPrint(
          '🔊 [NOTIF] Sound file: ${_soundFileExists ? "✅ EXISTS" : "❌ MISSING"} (${byteData.lengthInBytes} bytes)');
    } catch (e) {
      _soundFileExists = false;
      debugPrint('❌ [NOTIF] Sound file not found: $e');
    }
  }

  // ─── Request Permissions (Android) ─────────────────────────────────────────
  Future<void> _requestPermissions() async {
    if (!Platform.isAndroid) return;

    debugPrint('🔐 [NOTIF] Requesting Android permissions...');

    // 1. Notification permission (Android 13+)
    if (_isAndroid13OrHigher) {
      final status = await Permission.notification.status;
      debugPrint('📢 [NOTIF] Notification: $status');
      if (!status.isGranted) {
        final result = await Permission.notification.request();
        debugPrint('📢 [NOTIF] Notification result: $result');
      }
    }

    // 2. Exact alarm permission (Android 12+)
    if (_isAndroid12OrHigher) {
      final status = await Permission.scheduleExactAlarm.status;
      debugPrint('⏰ [NOTIF] Exact alarm: $status');
      if (!status.isGranted) {
        final result = await Permission.scheduleExactAlarm.request();
        debugPrint('⏰ [NOTIF] Exact alarm result: $result');
        if (!result.isGranted) {
          debugPrint(
              '⚠️ [NOTIF] Exact alarm denied - user must enable manually in Settings');
        }
      }
    }

    // 3. Battery optimization info
    final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
    debugPrint('🔋 [NOTIF] Battery optimization: $batteryStatus');
  }

  // ─── Create Notification Channels ──────────────────────────────────────────
  Future<void> _createChannels() async {
    if (!Platform.isAndroid) return;

    debugPrint('📺 [NOTIF] Creating notification channels...');

    final plugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (plugin == null) {
      debugPrint('❌ [NOTIF] Could not get Android plugin implementation');
      return;
    }

    // Channel untuk Adzan
    final adzanChannel = AndroidNotificationChannel(
      _adzanChannelId,
      _adzanChannelName,
      description: _adzanChannelDesc,
      importance: Importance.max,
      playSound: true,
      sound: _soundFileExists
          ? const RawResourceAndroidNotificationSound(_soundFileName)
          : null,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 1000, 500, 1000]),
    );

    // Channel untuk Silent
    final silentChannel = AndroidNotificationChannel(
      _silentChannelId,
      _silentChannelName,
      description: _silentChannelDesc,
      importance: Importance.high,
      playSound: false,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 500, 250, 500]),
    );

    try {
      await plugin.createNotificationChannel(adzanChannel);
      debugPrint('✅ [NOTIF] Created: $_adzanChannelId');
    } catch (e) {
      debugPrint('❌ [NOTIF] Failed adzan channel: $e');
    }

    try {
      await plugin.createNotificationChannel(silentChannel);
      debugPrint('✅ [NOTIF] Created: $_silentChannelId');
    } catch (e) {
      debugPrint('❌ [NOTIF] Failed silent channel: $e');
    }
  }

  // ─── Schedule Adzan (dengan suara) ─────────────────────────────────────────
  Future<void> scheduleAdzan({
    required int id,
    required String namaWaktu,
    required DateTime waktu,
  }) async {
    await _ensureInitialized();

    debugPrint('🕌 [NOTIF] Scheduling adzan: $namaWaktu at $waktu (id: $id)');

    final scheduledTime = tz.TZDateTime.from(waktu, tz.local);
    final now = tz.TZDateTime.now(tz.local);
    final diffMinutes = scheduledTime.difference(now).inMinutes;

    debugPrint(
        '🕐 [NOTIF] Now: $now | Scheduled: $scheduledTime | Diff: $diffMinutes min');

    if (diffMinutes < 0) {
      debugPrint(
          '⚠️ [NOTIF] Time is in past! Ensure caller handles next-day logic.');
    }

    // Sound: raw resource atau fallback
    AndroidNotificationSound? sound;
    if (_soundFileExists) {
      sound = const RawResourceAndroidNotificationSound(_soundFileName);
      debugPrint('🔊 [NOTIF] Using raw sound: $_soundFileName');
    }

    try {
      await _notifications.zonedSchedule(
        id,
        '🕌 Waktu $namaWaktu',
        'Telah masuk waktu shalat $namaWaktu',
        scheduledTime,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _adzanChannelId,
            _adzanChannelName,
            channelDescription: _adzanChannelDesc,
            importance: Importance.max,
            priority: Priority.max,
            sound: sound,
            playSound: true,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 1000, 500, 1000]),
            autoCancel: true,
            ongoing: false,
            fullScreenIntent: true,
            category: AndroidNotificationCategory.alarm,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: 'adzan.aiff',
          ),
        ),
        // ✅ Exact scheduling - matchDateTimeComponents DIHAPUS agar jadwal akurat
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('✅ [NOTIF] Scheduled adzan: $namaWaktu');
    } catch (e, stack) {
      debugPrint('❌ [NOTIF] Failed schedule adzan: $e');
      debugPrint('Stack: $stack');
      rethrow;
    }
  }

  // ─── Schedule Silent Notification ──────────────────────────────────────────
  Future<void> scheduleSilent({
    required int id,
    required String namaWaktu,
    required DateTime waktu,
    required String pesan,
  }) async {
    await _ensureInitialized();

    debugPrint('🔕 [NOTIF] Scheduling silent: $namaWaktu at $waktu (id: $id)');

    final scheduledTime = tz.TZDateTime.from(waktu, tz.local);

    try {
      await _notifications.zonedSchedule(
        id,
        '⏰ $namaWaktu',
        pesan,
        scheduledTime,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _silentChannelId,
            _silentChannelName,
            channelDescription: _silentChannelDesc,
            importance: Importance.high,
            priority: Priority.high,
            playSound: false,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 500, 250, 500]),
            autoCancel: true,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: false,
          ),
        ),
        // ✅ Exact scheduling - matchDateTimeComponents DIHAPUS agar jadwal akurat
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('✅ [NOTIF] Scheduled silent: $namaWaktu');
    } catch (e, stack) {
      debugPrint('❌ [NOTIF] Failed schedule silent: $e');
      debugPrint('Stack: $stack');
      rethrow;
    }
  }

  // ─── ✅ Play Adzan Manual ──────────────────────────────────────────────────
  Future<void> playAdzan() async {
    try {
      await _audioPlayer.setSource(AssetSource('sounds/adzan.mp3'));
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.resume();
      adzanPlayingNotifier.value = true; // ✅ Update notifier agar FAB muncul
      debugPrint('🔊 [NOTIF] Playing adzan manually');
    } catch (e) {
      debugPrint('❌ [NOTIF] Failed play adzan: $e');
      rethrow;
    }
  }

  // ─── ✅ Stop Adzan ─────────────────────────────────────────────────────────
  Future<void> stopAdzan() async {
    await _audioPlayer.stop();
    adzanPlayingNotifier.value = false; // ✅ Update notifier agar FAB hilang
    debugPrint('🔇 [NOTIF] Stopped adzan');
  }

  // ─── Cancel Notifications ──────────────────────────────────────────────────
  Future<void> cancelAll() async {
    await _notifications.cancelAll();
    debugPrint('🗑️ [NOTIF] Cancelled all');
  }

  Future<void> cancel(int id) async {
    await _notifications.cancel(id);
    debugPrint('🗑️ [NOTIF] Cancelled id: $id');
  }

  // ─── Notification Tap Handler ──────────────────────────────────────────────
  void _onNotificationTap(NotificationResponse response) {
    debugPrint(
        '👆 [NOTIF] Tapped: id=${response.id}, payload=${response.payload}');
    // ✅ Panggil callback jika ada (untuk show dialog di main.dart)
    if (onAdzanNotificationTap != null) {
      onAdzanNotificationTap!();
    }
  }

  // ─── UI Helper: Show Stop Adzan Dialog ─────────────────────────────────────
  static void showStopAdzanDialog(
    BuildContext context, {
    required VoidCallback onStop,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white, // ✅ Background putih
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ✅ Icon kecil + Judul "Persis Times" dalam satu baris
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon kecil di kiri
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F5E9), // Hijau muda background
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_active, // Icon notifikasi
                    size: 18,
                    color: Color(0xFF2d6a3f), // Hijau Persis
                  ),
                ),
                const SizedBox(width: 12),
                // Judul "Persis Times"
                Text(
                  'Persis Times',
                  style: GoogleFonts.elMessiri(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1A1A1A), // Hitam/abu gelap
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ✅ Text konten dengan warna abu
            const Text(
              'Hentikan suara adzan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                color: Color(0xFF555555), // Abu-abu
                height: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Nanti',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                color: Color(0xFF666666),
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              onStop();
            },
            icon: const Icon(Icons.stop, size: 18),
            label: const Text(
              'Stop Adzan',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2d6a3f), // Hijau Persis
              foregroundColor: Colors.white,
              elevation: 2,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
        actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────
  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      debugPrint('⚠️ [NOTIF] Auto-initializing NotificationService...');
      await init();
    }
  }

  // ─── Cleanup ───────────────────────────────────────────────────────────────
  Future<void> dispose() async {
    await _audioPlayer.dispose();
    adzanPlayingNotifier.dispose();
    _initialized = false;
    debugPrint('🔚 [NOTIF] NotificationService disposed');
  }
}

// ─── Extension ───────────────────────────────────────────────────────────────
extension Int64ListExtension on List<int> {
  Int64List toInt64List() => Int64List.fromList(this);
}
