// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/panels/kotak_kanan.dart
//
// Kotak kanan layar Minimalis (issue #68), bergiliran:
//   1. gerhana yang TERLIHAT dari lokasi masjid, lengkap dengan kontaknya
//      (masing-masing [_detikGerhana] detik);
//   2. panel konten (berita persis.or.id, petugas, kutipan, gambar,
//      video) satu putaran penuh.
// Bila keduanya kosong, kotak tidak ditampilkan (foto masjid lapang).
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../models/display_config.dart';
import '../models/strip_info.dart';
import '../widgets/content_slide_panel.dart';
import '../widgets/minimalis.dart';
import 'rotating_panel.dart';

/// Gerhana yang layak tampil di kotak kanan.
List<GerhanaRingkas> gerhanaTerlihat(
        DisplayConfig config, PanelStaticData? harian) =>
    !config.showGerhana || harian == null
        ? const []
        : harian.daftarGerhana.where((g) => g.terlihat).toList();

/// Apakah kotak kanan punya isi.
bool kotakKananAdaIsi(
        DisplayConfig config, PanelStaticData? harian, DateTime now) =>
    gerhanaTerlihat(config, harian).isNotEmpty ||
    slideAktif(config, now).isNotEmpty;

class KotakKanan extends StatefulWidget {
  final DisplayConfig config;
  final PanelStaticData? harian;
  final DateTime now;
  final double tz;
  final Object panelKey;

  const KotakKanan({
    super.key,
    required this.config,
    required this.harian,
    required this.now,
    required this.tz,
    required this.panelKey,
  });

  @override
  State<KotakKanan> createState() => _KotakKananState();
}

class _KotakKananState extends State<KotakKanan> {
  static const _detikGerhana = 15;

  /// Indeks gerhana yang sedang tampil; null = panel konten.
  int? _gerhana = 0;
  int _detik = 0;
  DateTime? _detikTerakhir;

  @override
  void didUpdateWidget(KotakKanan old) {
    super.didUpdateWidget(old);
    final now = widget.now;
    if (_detikTerakhir != null &&
        now.difference(_detikTerakhir!).inSeconds.abs() < 1) {
      return;
    }
    _detikTerakhir = now;
    final daftar = gerhanaTerlihat(widget.config, widget.harian);
    final adaKonten = slideAktif(widget.config, now).isNotEmpty;
    if (_gerhana == null) {
      if (!adaKonten && daftar.isNotEmpty) setState(() => _gerhana = 0);
      return; // maju lewat _kontenSelesai
    }
    if (daftar.isEmpty) {
      setState(() => _gerhana = null);
      return;
    }
    if (++_detik >= _detikGerhana) {
      _detik = 0;
      final berikut = _gerhana! + 1;
      setState(() {
        _gerhana = berikut < daftar.length ? berikut : (adaKonten ? null : 0);
      });
    }
  }

  void _kontenSelesai() {
    if (gerhanaTerlihat(widget.config, widget.harian).isEmpty) return;
    setState(() {
      _gerhana = 0;
      _detik = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final daftar = gerhanaTerlihat(widget.config, widget.harian);
    final adaKonten = slideAktif(widget.config, widget.now).isNotEmpty;
    final idx = _gerhana;
    final tampilGerhana = daftar.isNotEmpty && (idx != null || !adaKonten);

    return KartuMinimalis(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: tampilGerhana
              ? _KartuGerhana(
                  key: ValueKey('gerhana_${idx ?? 0}'),
                  g: daftar[(idx ?? 0) % daftar.length],
                  now: widget.now,
                  tz: widget.tz,
                )
              : ContentSlidePanel(
                  key: ValueKey('konten_${widget.panelKey}'),
                  config: widget.config,
                  minimalis: true,
                  foregroundColor: Minimalis.tinta,
                  accentColor: Minimalis.emas,
                  onCycleComplete: _kontenSelesai,
                ),
        ),
      ),
    );
  }
}

class _KartuGerhana extends StatelessWidget {
  final GerhanaRingkas g;
  final DateTime now;
  final double tz;

  const _KartuGerhana({
    super.key,
    required this.g,
    required this.now,
    required this.tz,
  });

  /// "Awal Penumbra (P1)" → kode "P1" + label pendek sesuai jenis.
  (String kode, String label, bool sorot) _kontak(GerhanaKontak k) {
    final m = RegExp(r'\((\w+)\)').firstMatch(k.label);
    final kode = m?.group(1) ?? '';
    if (g.bulan) {
      return switch (kode) {
        'P1' => ('P1', 'Awal penumbra', false),
        'U1' => ('U1', 'Awal sebagian', false),
        'U2' => ('U2', 'Awal total', true),
        'Mx' => ('Mx', 'Puncak', true),
        'U3' => ('U3', 'Akhir total', true),
        'U4' => ('U4', 'Akhir sebagian', false),
        'P4' => ('P4', 'Akhir penumbra', false),
        _ => (kode, k.label, false),
      };
    }
    final persen = g.magnitude == null
        ? ''
        : ' (${(g.magnitude! * 100).toStringAsFixed(1).replaceAll('.', ',')}%)';
    return switch (kode) {
      'U1' => ('C1', 'Awal gerhana', false),
      'U2' => ('C2', 'Awal total/cincin', true),
      'Mx' => ('Mx', 'Puncak$persen', true),
      'U3' => ('C3', 'Akhir total/cincin', true),
      'U4' => ('C4', 'Akhir gerhana', false),
      _ => (kode, k.label, false),
    };
  }

  String _jam(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:'
      '${d.second.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final warna = g.bulan ? Minimalis.gerhanaBulan : Minimalis.gerhanaMatahari;
    final lembut = warna.withValues(alpha: 0.1);
    final sisa = g.waktu.difference(now);

    final catatan = g.penumbral
        ? 'Tidak ada syariat salat gerhana untuk jenis ini'
        : (g.bulan
            ? 'Disunahkan salat gerhana (khusuf)'
            : 'Disunahkan salat gerhana (kusuf)');

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: FittedBox(
        // Mengisi kotak: kecil di landscape, membesar di portrait.
        fit: BoxFit.contain,
        child: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(g.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: Minimalis.serif,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: warna,
                  )),
              Text('${tanggalPanjang(g.waktu)} (${labelZona(tz)})',
                  style: const TextStyle(
                    fontFamily: Minimalis.sans,
                    fontSize: 14,
                    color: Minimalis.tinta,
                  )),
              const SizedBox(height: 4),
              Text(
                sisa.isNegative
                    ? 'Sedang berlangsung'
                    : sisaPanjang(sisa).replaceAll(' lagi', ''),
                style: const TextStyle(
                  fontFamily: Minimalis.sans,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: Minimalis.tinta,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Container(
                height: 2,
                margin: const EdgeInsets.symmetric(vertical: 10),
                color: Minimalis.garis,
              ),
              for (final k in g.kontak)
                if (k.waktu != null)
                  Builder(builder: (_) {
                    final (kode, label, sorot) = _kontak(k);
                    final redup = !k.visible;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: sorot ? lembut : null,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(children: [
                        SizedBox(
                          width: 40,
                          child: Text(kode,
                              style: TextStyle(
                                fontFamily: Minimalis.sans,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: warna,
                              )),
                        ),
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontFamily: Minimalis.sans,
                              fontSize: 15,
                              color: redup
                                  ? Minimalis.tintaRedup
                                  : Minimalis.tinta,
                            ),
                          ),
                        ),
                        if (redup)
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: Icon(Icons.visibility_off_outlined,
                                size: 15, color: Minimalis.tintaRedup),
                          ),
                        Text(_jam(k.waktu!),
                            style: TextStyle(
                              fontFamily: Minimalis.sans,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: redup
                                  ? Minimalis.tintaRedup
                                  : Minimalis.tinta,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            )),
                      ]),
                    );
                  }),
              if (g.kontak.any((k) => k.waktu != null && !k.visible))
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.visibility_off_outlined,
                          size: 13, color: Minimalis.tintaRedup),
                      SizedBox(width: 4),
                      Text('Bulan/Matahari di bawah ufuk',
                          style: TextStyle(
                            fontFamily: Minimalis.sans,
                            fontSize: 12,
                            color: Minimalis.tintaRedup,
                          )),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Text(catatan,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: Minimalis.sans,
                    fontSize: 13,
                    color: Minimalis.tintaRedup,
                  )),
              if (!g.bulan) ...[
                const SizedBox(height: 6),
                const Text('Jangan menatap Matahari tanpa filter khusus',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: Minimalis.sans,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Minimalis.peringatan,
                    )),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
