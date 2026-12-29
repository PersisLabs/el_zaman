// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/templates/klasik_template.dart
//
// Template Klasik (landscape) — versi LAMA, sebelum ada template
// Sidebar & Jam: HeaderZone, InfoPanel di kiri (32% lebar layar) +
// ContentSlidePanel di kanan, SalatBarZone besar di bawah (waktu salat
// berikutnya ditandai blok emas lengkap dengan hitung mundurnya).
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../../../providers/location_provider.dart';
import '../models/display_config.dart';
import '../zones/header_zone.dart';
import '../zones/salat_bar_zone.dart';
import '../zones/running_text_zone.dart';
import '../panels/info_panel.dart';
import '../widgets/content_slide_panel.dart';

class KlasikTemplate extends StatelessWidget {
  final DateTime now;
  final DisplayConfig config;
  final List<Map<String, dynamic>> waktuSalat;
  final String tanggalHijriah;
  final LocationProvider loc;

  /// Dipakai sebagai ValueKey untuk InfoPanel/ContentSlidePanel —
  /// dinaikkan oleh DisplayPage tiap kali pengaturan disimpan, supaya
  /// kedua widget itu di-rebuild total (state internalnya di-reset)
  /// alih-alih menyambung state lama dengan config baru.
  final int infoPanelKey;

  const KlasikTemplate({
    super.key,
    required this.now,
    required this.config,
    required this.waktuSalat,
    required this.tanggalHijriah,
    required this.loc,
    required this.infoPanelKey,
  });

  @override
  Widget build(BuildContext context) {
    final th = config.theme;

    return LayoutBuilder(builder: (context, c) {
      // Jadwal salat ±26% tinggi layar supaya terbaca dari belakang
      // masjid (di TV 1080p tinggi layar ±540 dp).
      final tinggiJadwal = (c.maxHeight * 0.26)
          .clamp(SalatBarZone.heightFor(compact: false), 230.0);

      return Column(children: [
        HeaderZone(
          now: now,
          config: config,
          tanggalHijriah: tanggalHijriah,
          locationName: loc.locationName,
          latitude: loc.latitude,
          longitude: loc.longitude,
          elevation: loc.elevation,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: c.maxWidth * 0.32,
                  child: InfoPanel(
                    key: ValueKey(infoPanelKey),
                    now: now,
                    config: config,
                    waktuSalat: waktuSalat,
                  ),
                ),
                Expanded(
                  child: ContentSlidePanel(
                    key: ValueKey('content_$infoPanelKey'),
                    config: config,
                    foregroundColor: Colors.white,
                    accentColor: th.activeColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        SalatBarZone(
          waktuSalat: waktuSalat,
          now: now,
          config: config,
          height: tinggiJadwal,
        ),
        if (config.runningTextAktif) RunningTextZone(config: config),
      ]);
    });
  }
}
