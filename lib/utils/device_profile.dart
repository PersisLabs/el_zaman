// ═══════════════════════════════════════════════════════════════════
// FILE: lib/utils/device_profile.dart
//
// Deteksi perangkat Android TV (lewat MethodChannel ke MainActivity).
// Dipakai untuk: mengunci orientasi landscape, menyembunyikan pilihan
// portrait, dan langsung membuka layar display saat boot (mode kiosk).
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class DeviceProfile {
  static const _channel = MethodChannel('el_zaman/device');

  static bool _isTv = false;

  /// true bila aplikasi berjalan di Android TV.
  static bool get isTv => _isTv;

  /// Panggil sekali di main() sebelum runApp.
  static Future<void> init() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      _isTv = await _channel.invokeMethod<bool>('isTv') ?? false;
    } on PlatformException catch (e) {
      debugPrint('DeviceProfile.isTv gagal: $e');
    } on MissingPluginException {
      // Mis. di test — anggap bukan TV.
    }
  }

  /// Orientasi bawaan aplikasi: TV selalu landscape, HP portrait.
  static List<DeviceOrientation> get defaultOrientations => _isTv
      ? const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight
        ]
      : const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown];
}
