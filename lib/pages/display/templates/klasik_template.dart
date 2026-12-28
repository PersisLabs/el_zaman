// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/templates/klasik_template.dart
//
// Template Klasik (landscape) — versi LAMA, sebelum ada template
// Sidebar & Jam: HeaderZone gaya lama (legacyStyle: true), InfoPanel
// di kiri (33% lebar layar) + ContentSlidePanel di kanan, SalatBarZone
// di bawah dengan NextSalatBadge mengambang di atasnya.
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: MediaQuery.of(context).size.width * 0.33,
              child: InfoPanel(
                key: ValueKey(infoPanelKey),
                now: now,
                config: config,
                waktuSalat: waktuSalat,
              ),
            ),
            Expanded(
              // Jarak bawah: ruang untuk badge "Menjelang ..." yang duduk
              // di atas bar salat, agar tidak menutupi bingkai konten.
              child: Padding(
                padding: const EdgeInsets.only(bottom: 30),
                child: ContentSlidePanel(
                  key: ValueKey('content_$infoPanelKey'),
                  config: config,
                  foregroundColor: Colors.white,
                  accentColor: th.activeColor,
                ),
              ),
            ),
          ],
        ),
      ),
      Stack(
        clipBehavior: Clip.none,
        children: [
          SalatBarZone(waktuSalat: waktuSalat, now: now, config: config),
          // Badge "Menjelang ..." duduk tepat di atas garis emas bar,
          // tidak menutupi kaligrafi nama salat di sel terakhir.
          Positioned(
            right: 16,
            top: 0,
            child: FractionalTranslation(
              translation: const Offset(0, -1.2),
              child: NextSalatBadge(
                  waktuSalat: waktuSalat, now: now, config: config),
            ),
          ),
        ],
      ),
      if (config.runningTextAktif) RunningTextZone(config: config),
    ]);
  }
}
