// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/services/falak_sumber.dart
//
// Sumber data falak untuk layar Minimalis (strip info & kotak kanan):
//   • data harian (kiblat, Rashdul Qiblat, antipoda, hari besar, gerhana)
//     → dihitung sekali sehari di isolate, disimpan di PanelCache;
//   • posisi Matahari & Bulan → dihitung ulang tiap [_jedaRealtime].
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../providers/location_provider.dart';
import '../../../providers/settings_provider.dart';
import '../panels/rotating_panel.dart';
import 'falak_realtime.dart';
import 'panel_cache.dart';

class FalakSumber extends ChangeNotifier {
  static const _jedaRealtime = Duration(seconds: 10);

  PanelStaticData? harian;
  RealtimeResult? posisi;

  String? _kunciHarian;
  bool _sibukHarian = false;
  bool _sibukPosisi = false;
  DateTime? _posisiTerakhir;
  bool _dibuang = false;

  /// Dipanggil tiap detik oleh layar. Murah: hanya menghitung ulang bila
  /// hari/lokasi/metode berubah, atau posisi sudah lewat 10 detik.
  void perbarui(DateTime now, LocationProvider loc, SettingsProvider sets) {
    if (!loc.ready) return;
    final tz = sets.useDST ? loc.timezoneOffset + 1 : loc.timezoneOffset;
    final kunci = '${now.year}-${now.month}-${now.day}|${loc.latitude}|'
        '${loc.longitude}|${sets.kiblat}|${sets.kalenderKey}|$tz';
    if (kunci != _kunciHarian && !_sibukHarian) {
      unawaited(_hitungHarian(kunci, now, loc, sets, tz));
    }
    if (!_sibukPosisi &&
        (_posisiTerakhir == null ||
            now.difference(_posisiTerakhir!).abs() >= _jedaRealtime)) {
      unawaited(_hitungPosisi(now, loc, tz));
    }
  }

  Future<void> _hitungHarian(String kunci, DateTime now, LocationProvider loc,
      SettingsProvider sets, double tz) async {
    _sibukHarian = true;
    try {
      final cache = await PanelCache.load(
          date: now,
          gLon: loc.longitude,
          gLat: loc.latitude,
          azQiblat: sets.kiblat,
          kalenderKey: sets.kalenderKey);
      if (cache != null) {
        harian = cache;
        _kunciHarian = kunci;
        if (!_dibuang) notifyListeners();
        return;
      }
      final hasil = await compute(
        hitungPanelIsolate,
        PanelIsolateInput(
          day: now.day,
          month: now.month,
          year: now.year,
          gLon: loc.longitude,
          gLat: loc.latitude,
          elev: loc.elevation,
          tmZn: tz,
          kalenderKey: sets.kalenderKey,
          azQiblat: sets.kiblat,
        ),
      );
      harian = hasil;
      _kunciHarian = kunci;
      unawaited(PanelCache.save(
          data: hasil,
          date: now,
          gLon: loc.longitude,
          gLat: loc.latitude,
          azQiblat: sets.kiblat,
          kalenderKey: sets.kalenderKey));
      if (!_dibuang) notifyListeners();
    } catch (e) {
      debugPrint('❌ [FALAK] data harian: $e');
    } finally {
      _sibukHarian = false;
    }
  }

  Future<void> _hitungPosisi(
      DateTime now, LocationProvider loc, double tz) async {
    _sibukPosisi = true;
    _posisiTerakhir = now;
    try {
      posisi = await compute(
        hitungRealtimeIsolate,
        RealtimeInput(
          day: now.day,
          month: now.month,
          year: now.year,
          hour: now.hour + now.minute / 60.0 + now.second / 3600.0,
          gLon: loc.longitude,
          gLat: loc.latitude,
          elev: loc.elevation,
          tmZn: tz,
        ),
      );
      if (!_dibuang) notifyListeners();
    } catch (e) {
      debugPrint('❌ [FALAK] posisi: $e');
    } finally {
      _sibukPosisi = false;
    }
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
