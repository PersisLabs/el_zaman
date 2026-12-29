// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/templates/sidebar_jam_template.dart
//
// Template Sidebar Kiri + Jam Analog (landscape). Blok tengah kolom
// konten menampilkan InfoPanel dan ContentSlidePanel BERGANTIAN,
// masing-masing tampil sampai satu putaran rotasi internalnya sendiri
// selesai (lewat callback onCycleComplete) — bukan berdampingan lagi.
//
// State `_showInfo` (panel mana yang sedang tampil) sengaja disimpan
// DI SINI (bukan di DisplayPage) karena ini murni detail internal
// template ini — template lain tidak perlu tahu atau peduli soal itu.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../../../providers/location_provider.dart';
import '../models/display_config.dart';
import '../widgets/display_background_layer.dart';
import '../zones/header_zone_sidebar.dart';
import '../zones/salat_bar_zone.dart';
import '../zones/salat_sidebar_zone.dart';
import '../zones/running_text_zone.dart';
import '../panels/info_panel.dart';
import '../widgets/content_slide_panel.dart';

class SidebarJamTemplate extends StatefulWidget {
  final DateTime now;
  final DisplayConfig config;
  final List<Map<String, dynamic>> waktuSalat;
  final String tanggalHijriah;
  final LocationProvider loc;

  /// Sama seperti di KlasikTemplate — dipakai sebagai ValueKey DAN
  /// sebagai penanda "pengaturan baru saja disimpan" (lihat
  /// didUpdateWidget di bawah) untuk mereset urutan tampil kembali
  /// ke InfoPanel dulu.
  final int infoPanelKey;

  const SidebarJamTemplate({
    super.key,
    required this.now,
    required this.config,
    required this.waktuSalat,
    required this.tanggalHijriah,
    required this.loc,
    required this.infoPanelKey,
  });

  @override
  State<SidebarJamTemplate> createState() => _SidebarJamTemplateState();
}

class _SidebarJamTemplateState extends State<SidebarJamTemplate> {
  bool _showInfo = true;

  @override
  void didUpdateWidget(covariant SidebarJamTemplate old) {
    super.didUpdateWidget(old);
    // ── infoPanelKey berubah = pengaturan baru saja disimpan — ──
    // reset urutan tampil ke InfoPanel dulu, konsisten dengan
    // perilaku sebelumnya.
    if (old.infoPanelKey != widget.infoPanelKey) {
      setState(() => _showInfo = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final th = cfg.theme;
    final now = widget.now;
    final waktuSalat = widget.waktuSalat;
    final infoPanelKey = widget.infoPanelKey;

    return LayoutBuilder(
      builder: (context, constraints) {
        final sidebarWidth = constraints.maxWidth * 0.20;

        // ── Jam analog (digambar di salat_sidebar_zone.dart) sengaja ──
        // menonjol ke kanan melewati tepi sidebar sejauh sidebarWidth
        // * 0.75. Blok konten diberi padding-kiri sebesar itu + jarak
        // tambahan, supaya kotak InfoPanel/ContentSlidePanel tidak
        // tertimpa jam analog.
        const gapSetelahJam = 28.0;
        final contentLeftInset = sidebarWidth * 0.75 + gapSetelahJam;

        return Stack(
          children: [
            Positioned.fill(
              child: Row(children: [
                SizedBox(width: sidebarWidth),
                Expanded(
                  child: Stack(children: [
                    DisplayBackgroundLayer(
                      config: cfg,
                      pageBgColor: th.isLight ? th.background : Colors.black,
                    ),
                    Column(children: [
                      HeaderZoneSidebar(
                        now: now,
                        config: cfg,
                        tanggalHijriah: widget.tanggalHijriah,
                        locationName: widget.loc.locationName,
                        latitude: widget.loc.latitude,
                        longitude: widget.loc.longitude,
                        elevation: widget.loc.elevation,
                        nextSalatBadge: NextSalatBadge(
                          waktuSalat: waktuSalat,
                          now: now,
                          config: cfg,
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: contentLeftInset),
                          child: Center(
                            child: FractionallySizedBox(
                              widthFactor: 0.92,
                              heightFactor: 0.9,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 600),
                                child: _showInfo
                                    ? InfoPanel(
                                        key: ValueKey('seq_info_$infoPanelKey'),
                                        now: now,
                                        config: cfg,
                                        waktuSalat: waktuSalat,
                                        onCycleComplete: () {
                                          if (!mounted) return;
                                          setState(() => _showInfo = false);
                                        },
                                      )
                                    : ContentSlidePanel(
                                        key: ValueKey(
                                            'seq_content_$infoPanelKey'),
                                        config: cfg,
                                        foregroundColor: Colors.white,
                                        accentColor: th.activeColor,
                                        onCycleComplete: () {
                                          if (!mounted) return;
                                          setState(() => _showInfo = true);
                                        },
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (cfg.runningTextAktif) RunningTextZone(config: cfg),
                    ]),
                  ]),
                ),
              ]),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: SalatSidebarZone(
                waktuSalat: waktuSalat,
                now: now,
                config: cfg,
                width: sidebarWidth,
              ),
            ),
          ],
        );
      },
    );
  }
}
