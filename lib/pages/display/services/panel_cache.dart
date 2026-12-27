// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/services/panel_cache.dart
// ═══════════════════════════════════════════════════════════════════

import 'package:shared_preferences/shared_preferences.dart';
import '../panels/rotating_panel.dart' show PanelStaticData;

class PanelCache {
  static const _kDataKey = 'panel_static_data_v7'; // ← bump version
  static const _kMetaKey = 'panel_static_meta_v7'; // ← bump version

  static Future<void> save({
    required PanelStaticData data,
    required DateTime date,
    required double gLon,
    required double gLat,
    String azQiblat = 'spherical',
    String kalenderKey = 'mabims',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kDataKey, data.toJsonString());
      await prefs.setString(
          _kMetaKey, _encodeMeta(date, gLon, gLat, azQiblat, kalenderKey));
    } catch (_) {}
  }

  static Future<PanelStaticData?> load({
    required DateTime date,
    required double gLon,
    required double gLat,
    String azQiblat = 'spherical',
    String kalenderKey = 'mabims',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dataJson = prefs.getString(_kDataKey);
      final metaJson = prefs.getString(_kMetaKey);
      if (dataJson == null || metaJson == null) return null;

      if (!_metaMatches(metaJson, date, gLon, gLat, azQiblat, kalenderKey)) {
        return null;
      }

      return PanelStaticData.fromJsonString(dataJson);
    } catch (_) {
      return null;
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────

  static String _encodeMeta(DateTime date, double gLon, double gLat,
      String azQiblat, String kalenderKey) {
    final d = '${date.year}-${date.month}-${date.day}';
    final lon = gLon.toStringAsFixed(2);
    final lat = gLat.toStringAsFixed(2);
    return '$d|$lon|$lat|$azQiblat|$kalenderKey'; // ← tambah kalenderKey
  }

  static bool _metaMatches(String metaJson, DateTime date, double gLon,
      double gLat, String azQiblat, String kalenderKey) {
    final expected = _encodeMeta(date, gLon, gLat, azQiblat, kalenderKey);
    return metaJson == expected;
  }
}
