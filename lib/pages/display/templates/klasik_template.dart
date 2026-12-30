// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/templates/klasik_template.dart
//
// Layar utama "Minimalis" (issue #66/#68), menggantikan tata letak
// Klasik lama:
//   ┌──────────── header putih: jam · masjid · tanggal ────────────┐
//   │                                                  ┌─────────┐ │
//   │              foto masjid (lapang)                │ kotak   │ │
//   │                                                  │ kanan   │ │
//   │        ┌──────── strip info bergiliran ────────┐ └─────────┘ │
//   └────────────── bar jadwal salat putih ────────────────────────┘
//    teks berjalan
// Dipakai untuk landscape maupun portrait (kotak kanan pindah ke tengah).
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/location_provider.dart';
import '../../../providers/settings_provider.dart';
import '../models/display_config.dart';
import '../models/strip_info.dart';
import '../panels/kotak_kanan.dart';
import '../services/falak_sumber.dart';
import '../zones/header_minimalis.dart';
import '../zones/running_text_zone.dart';
import '../zones/salat_bar_minimalis.dart';
import '../zones/strip_info_zone.dart';

class KlasikTemplate extends StatefulWidget {
  final DateTime now;
  final DisplayConfig config;
  final List<Map<String, dynamic>> waktuSalat;
  final String tanggalHijriah;
  final LocationProvider loc;

  /// Dinaikkan DisplayPage tiap kali pengaturan disimpan, supaya panel
  /// konten di-reset total.
  final int infoPanelKey;

  final bool portrait;

  const KlasikTemplate({
    super.key,
    required this.now,
    required this.config,
    required this.waktuSalat,
    required this.tanggalHijriah,
    required this.loc,
    required this.infoPanelKey,
    this.portrait = false,
  });

  @override
  State<KlasikTemplate> createState() => _KlasikTemplateState();
}

class _KlasikTemplateState extends State<KlasikTemplate> {
  final _falak = FalakSumber();

  @override
  void initState() {
    super.initState();
    _falak.addListener(_ubah);
    WidgetsBinding.instance.addPostFrameCallback((_) => _perbarui());
  }

  @override
  void didUpdateWidget(KlasikTemplate old) {
    super.didUpdateWidget(old);
    _perbarui();
  }

  void _perbarui() {
    if (!mounted) return;
    _falak.perbarui(widget.now, widget.loc, context.read<SettingsProvider>());
  }

  void _ubah() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _falak.removeListener(_ubah);
    _falak.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final now = widget.now;
    final sets = context.watch<SettingsProvider>();
    final tz =
        sets.useDST ? widget.loc.timezoneOffset + 1 : widget.loc.timezoneOffset;

    final strip = susunStripInfo(
      config: cfg,
      now: now,
      tz: tz,
      waktuSalat: widget.waktuSalat,
      harian: _falak.harian,
      posisi: _falak.posisi,
    );
    final adaKotak = kotakKananAdaIsi(cfg, _falak.harian, now);

    return LayoutBuilder(builder: (context, c) {
      final H = c.maxHeight, W = c.maxWidth;
      final p = widget.portrait;
      final tinggiHeader = (H * (p ? 0.14 : 0.165)).clamp(64.0, 220.0);
      final tinggiBar = (H * (p ? 0.11 : 0.19)).clamp(78.0, 230.0);
      final tinggiStrip = (H * (p ? 0.07 : 0.062)).clamp(26.0, 110.0);
      final jarak = (H * 0.018).clamp(6.0, 20.0);

      final kotak = KotakKanan(
        config: cfg,
        harian: _falak.harian,
        now: now,
        tz: tz,
        panelKey: widget.infoPanelKey,
      );

      return Column(children: [
        HeaderMinimalis(
          now: now,
          config: cfg,
          tanggalHijriah: widget.tanggalHijriah,
          lokasi: widget.loc.locationName,
          waktuSalat: widget.waktuSalat,
          tinggi: tinggiHeader,
          ringkas: p,
        ),
        Expanded(
          child: Padding(
            padding:
                EdgeInsets.fromLTRB(jarak * 1.4, jarak, jarak * 1.4, jarak),
            child: !adaKotak
                ? const SizedBox.expand()
                : p
                    ? kotak
                    : Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(width: W * 0.3, child: kotak),
                      ),
          ),
        ),
        if (strip.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: jarak * 0.6),
            child: StripInfoZone(
                items: strip, now: now, tinggi: tinggiStrip, duaBaris: p),
          ),
        SalatBarMinimalis(
          waktuSalat: widget.waktuSalat,
          now: now,
          config: cfg,
          tinggi: tinggiBar,
        ),
        if (cfg.runningTextAktif) RunningTextZone(config: cfg, minimalis: true),
      ]);
    });
  }
}
