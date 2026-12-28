// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/services/display_prefs.dart
// DESKRIPSI: Persistence untuk DisplayConfig via SharedPreferences
// ═══════════════════════════════════════════════════════════════════

import 'package:shared_preferences/shared_preferences.dart';
import '../models/display_config.dart';

class DisplayPrefs {
  static const _kKey = 'display_config_v2';

  static Future<DisplayConfig> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_kKey);
      if (json == null) return const DisplayConfig();
      return DisplayConfig.fromJsonString(json);
    } catch (_) {
      return const DisplayConfig();
    }
  }

  /// true bila pengaturan display sudah pernah disimpan (setup awal selesai).
  static Future<bool> hasSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_kKey);
    } catch (_) {
      return false;
    }
  }

  static Future<void> save(DisplayConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kKey, config.toJsonString());
  }
}
