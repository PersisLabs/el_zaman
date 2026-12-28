// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/services/azan_audio_service.dart
// DESKRIPSI: Pemutar suara azan & tanda iqamah untuk layar display (TV).
//
// Terpisah dari NotificationService: notifikasi memutar suara lewat
// channel notifikasi (bisa senyap di Android TV), sedangkan layar
// display memutar langsung lewat speaker TV selama aplikasi terbuka.
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Waktu salat wajib yang diazankan.
const List<String> waktuAzan = ['Subuh', 'Zuhur', 'Asar', 'Magrib', 'Isya'];

/// Berapa lama setelah masuk waktu azan masih boleh dimulai. Memberi
/// toleransi bila aplikasi baru dibuka / layar sempat sibuk tepat di
/// menit azan, tanpa memutar azan yang sudah lama lewat.
const Duration jendelaMulaiAzan = Duration(minutes: 2);

/// Nama waktu salat wajib yang azannya jatuh tempo pada [now]
/// (dalam [jendelaMulaiAzan] setelah jamnya), atau null.
///
/// [waktuSalat] format: `[{'nama': 'Subuh', 'jam': '04:30'}, ...]`.
String? azanJatuhTempo({
  required List<Map<String, dynamic>> waktuSalat,
  required DateTime now,
}) {
  for (final w in waktuSalat) {
    final nama = w['nama'] as String?;
    final jam = w['jam'] as String?;
    if (nama == null || jam == null || !waktuAzan.contains(nama)) continue;
    final p = jam.split(':');
    if (p.length != 2) continue;
    final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
    if (h == null || m == null) continue;
    final t = DateTime(now.year, now.month, now.day, h, m);
    if (!now.isBefore(t) && now.isBefore(t.add(jendelaMulaiAzan))) {
      return nama;
    }
  }
  return null;
}

class AzanAudioService {
  AzanAudioService._();
  static final AzanAudioService instance = AzanAudioService._();

  static const _azanAsset = 'sounds/adzan.mp3';
  static const _beepAsset = 'sounds/beep.mp3';

  AudioPlayer? _player;
  StreamSubscription<void>? _doneSub;

  /// Label yang sedang diputar (mis. 'Azan Subuh'), null bila diam.
  final ValueNotifier<String?> sedangDiputar = ValueNotifier<String?>(null);

  bool get isPlaying => sedangDiputar.value != null;

  AudioPlayer _ensurePlayer() {
    final p = _player ??= AudioPlayer(playerId: 'display_azan');
    _doneSub ??= p.onPlayerComplete.listen((_) => sedangDiputar.value = null);
    return p;
  }

  /// Putar azan. [volume] 0–100. [filePath] berkas audio lokal pengganti
  /// suara bawaan (opsional); bila gagal dibuka, kembali ke suara bawaan.
  Future<void> playAzan({
    required String label,
    int volume = 100,
    String? filePath,
  }) =>
      _play(label: label, asset: _azanAsset, volume: volume, file: filePath);

  /// Bunyi tanda singkat (iqamah / salat Jumat dimulai).
  Future<void> playBeep({int volume = 100}) =>
      _play(label: 'Tanda iqamah', asset: _beepAsset, volume: volume);

  Future<void> _play({
    required String label,
    required String asset,
    required int volume,
    String? file,
  }) async {
    try {
      final p = _ensurePlayer();
      await p.stop();
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setVolume((volume.clamp(0, 100)) / 100.0);
      sedangDiputar.value = label;
      if (file != null && file.isNotEmpty) {
        try {
          await p.play(DeviceFileSource(file));
          return;
        } catch (e) {
          debugPrint('⚠️ [AZAN] Berkas $file gagal, pakai suara bawaan: $e');
        }
      }
      await p.play(AssetSource(asset));
    } catch (e) {
      sedangDiputar.value = null;
      debugPrint('❌ [AZAN] Gagal memutar $label: $e');
    }
  }

  Future<void> stop() async {
    sedangDiputar.value = null;
    try {
      await _player?.stop();
    } catch (_) {}
  }
}
