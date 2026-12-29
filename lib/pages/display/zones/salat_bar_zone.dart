import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import '../models/display_config.dart';
import '../widgets/ornaments.dart';

DateTime? _jamHariIni(String jam, DateTime now) {
  try {
    final p = jam.split(':');
    if (p.length != 2) return null;
    return DateTime(
        now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
  } catch (_) {
    return null;
  }
}

/// Waktu salat berikutnya di antara [items] (urut sesuai jadwal hari ini).
///
/// Item yang jamnya lebih kecil dari item sebelumnya (mis. Akhir Isya
/// 00:xx) dianggap jatuh ESOK HARI. Bila semua sudah lewat → item pertama
/// (Subuh) esok hari. `index` menunjuk posisi di [items].
({int index, String nama, Duration sisa})? cariSalatBerikutnya(
    List<Map<String, dynamic>> items, DateTime now) {
  if (items.isEmpty) return null;
  for (int i = 0; i < items.length; i++) {
    final waktu = _jamHariIni(items[i]['jam'] as String, now);
    if (waktu == null) continue;
    var lintasTengahMalam = false;
    if (i > 0) {
      final prev = _jamHariIni(items[i - 1]['jam'] as String, now);
      if (prev != null && waktu.isBefore(prev)) lintasTengahMalam = true;
    }
    final efektif =
        lintasTengahMalam ? waktu.add(const Duration(days: 1)) : waktu;
    if (efektif.isAfter(now)) {
      return (
        index: i,
        nama: items[i]['nama'] as String,
        sisa: efektif.difference(now),
      );
    }
  }
  final first = _jamHariIni(items.first['jam'] as String, now);
  if (first == null) return null;
  return (
    index: 0,
    nama: items.first['nama'] as String,
    sisa: first.add(const Duration(days: 1)).difference(now),
  );
}

/// Format sisa waktu `j:mm:ss`.
String formatSisaWaktu(Duration d) {
  final dur = d.isNegative ? Duration.zero : d;
  final m = (dur.inMinutes % 60).toString().padLeft(2, '0');
  final s = (dur.inSeconds % 60).toString().padLeft(2, '0');
  return '${dur.inHours}:$m:$s';
}

/// Waktu salat yang ditampilkan sesuai pengaturan (Syuruk, Duha, Akhir
/// Isya bisa disembunyikan).
List<Map<String, dynamic>> salatTampil(
    List<Map<String, dynamic>> waktuSalat, DisplayConfig config) {
  return waktuSalat.where((w) {
    final nama = w['nama'] as String;
    if (nama == 'Syuruk' && !config.showSyuruk) return false;
    if (nama == 'Duha' && !config.showDuha) return false;
    if (nama == 'Akhir Isya' && !config.showAkhirIsya) return false;
    return true;
  }).toList();
}

/// Baris jadwal salat di bawah layar (template Klasik & portrait).
///
/// Dirancang untuk dibaca dari belakang masjid: tinggi bar mengikuti
/// tinggi layar ([height]), dan waktu salat BERIKUTNYA ditandai blok emas
/// pekat lengkap dengan hitung mundurnya.
class SalatBarZone extends StatelessWidget {
  final List<Map<String, dynamic>> waktuSalat;
  final DateTime now;
  final DisplayConfig config;
  final bool compact;

  /// Tinggi bar. Null → tinggi minimum [heightFor].
  final double? height;

  const SalatBarZone({
    super.key,
    required this.waktuSalat,
    required this.now,
    required this.config,
    this.compact = false,
    this.height,
  });

  /// Tinggi minimum bar.
  static double heightFor({required bool compact}) => compact ? 74 : 92;

  @override
  Widget build(BuildContext context) {
    final terang = config.theme.isLight;
    final palet = PaletPita(terang);
    final items = salatTampil(waktuSalat, config);
    final h = height ?? heightFor(compact: compact);
    final next = cariSalatBerikutnya(items, now);

    return Container(
      height: h,
      decoration: BoxDecoration(
        color: terang ? Iluminasi.pitaGading : null,
        gradient: terang
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.55),
                  Colors.black.withValues(alpha: 0.8),
                ],
              ),
      ),
      child: Column(children: [
        GoldRule(star: false, color: Iluminasi.gold, thickness: 1.5),
        Expanded(
          child: items.isEmpty
              ? const SizedBox.shrink()
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, w) in items.indexed) ...[
                      if (i > 0 && i != next?.index && i - 1 != next?.index)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: h * 0.16),
                          child: GoldRuleVertical(
                            color: Iluminasi.gold.withValues(alpha: 0.45),
                          ),
                        )
                      else if (i > 0)
                        const SizedBox(width: 1),
                      Expanded(
                        child: _SalatCell(
                          nama: w['nama'] as String,
                          jam: w['jam'] as String,
                          berikutnya: i == next?.index,
                          sisa: i == next?.index ? next!.sisa : null,
                          palet: palet,
                          tinggi: h,
                          compact: compact,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ]),
    );
  }
}

class _SalatCell extends StatelessWidget {
  final String nama;
  final String jam;
  final bool berikutnya;
  final Duration? sisa;
  final PaletPita palet;
  final double tinggi;
  final bool compact;

  const _SalatCell({
    required this.nama,
    required this.jam,
    required this.berikutnya,
    required this.sisa,
    required this.palet,
    required this.tinggi,
    required this.compact,
  });

  static const _tintaEmas = Color(0xFF231A06);

  @override
  Widget build(BuildContext context) {
    final arab = Iluminasi.arabOf(nama);
    final t = tinggi;
    final cArab = berikutnya ? _tintaEmas.withValues(alpha: 0.8) : palet.emas;
    final cNama = berikutnya ? _tintaEmas : palet.tintaRedup;
    final cJam = berikutnya ? _tintaEmas : palet.tinta;

    Widget pas(Widget w) => FittedBox(fit: BoxFit.scaleDown, child: w);

    final isi = Padding(
      padding:
          EdgeInsets.symmetric(horizontal: compact ? 3 : 6, vertical: t * 0.05),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (arab != null)
            pas(Text(
              arab,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: Iluminasi.serif,
                fontSize: t * 0.15,
                height: 1.2,
                color: cArab,
              ),
            )),
          pas(Text(
            nama,
            style: TextStyle(
              fontFamily: Iluminasi.sans,
              fontSize: t * 0.1,
              letterSpacing: 0.4,
              fontWeight: berikutnya ? FontWeight.w600 : FontWeight.w500,
              height: 1.15,
              color: cNama,
            ),
          )),
          pas(Text(
            jam,
            style: TextStyle(
              fontFamily: Iluminasi.serif,
              fontSize: t * 0.34,
              fontWeight: FontWeight.w700,
              height: 1.05,
              color: cJam,
            ),
          )),
          if (sisa != null)
            pas(Text(
              '−${formatSisaWaktu(sisa!)}',
              style: TextStyle(
                fontFamily: Iluminasi.sans,
                fontSize: t * 0.11,
                fontWeight: FontWeight.w600,
                height: 1.1,
                color: _tintaEmas.withValues(alpha: 0.85),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            )),
        ],
      ),
    );

    if (!berikutnya) return isi;

    // Blok emas pekat: penanda waktu salat berikutnya, terbaca dari jauh.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Iluminasi.goldLight, Iluminasi.gold],
        ),
        boxShadow: [
          BoxShadow(color: Color(0x40000000), blurRadius: 10, spreadRadius: 1),
        ],
      ),
      child: isi,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// NEXT SALAT BADGE
// ═══════════════════════════════════════════════════════════════════

class NextSalatBadge extends StatelessWidget {
  final List<Map<String, dynamic>> waktuSalat;
  final DateTime now;
  final DisplayConfig config;
  final bool compact;

  // ── BARU: kalau diisi, warna aksen (jarum-ish text & icon) badge ──
  // ini akan PAKSA memakai warna ini, TIDAK ikut tema (config.theme.
  // activeColor). Dipakai khusus di template Sidebar & Jam Analog
  // supaya tampilannya tetap gold, terlepas dari tema apa yang dipilih
  // user di pengaturan. Default null → perilaku ASLI (ikut tema),
  // jadi Klasik & Portrait tidak terpengaruh sama sekali.
  final Color? forceAccentColor;

  const NextSalatBadge({
    super.key,
    required this.waktuSalat,
    required this.now,
    required this.config,
    this.compact = false,
    this.forceAccentColor,
  });

  ({String nama, Duration sisa})? get _nextSalat {
    final n = cariSalatBerikutnya(waktuSalat, now);
    return n == null ? null : (nama: n.nama, sisa: n.sisa);
  }

  String _fmtSisa(Duration d) => formatSisaWaktu(d);

  @override
  Widget build(BuildContext context) {
    final next = _nextSalat;
    if (next == null) return const SizedBox.shrink();

    final activeColor = forceAccentColor ?? config.theme.activeColor;
    final fs = compact ? 11.0 : 13.0;

    return IlluminatedFrame(
      radius: 22,
      corners: false,
      color: Iluminasi.gold,
      fill: Colors.black.withValues(alpha: 0.72),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 5 : 7,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          KhatamStar(size: compact ? 7 : 9, color: activeColor),
          const SizedBox(width: 8),
          Text(
            'Menjelang ',
            style: TextStyle(
              fontFamily: Iluminasi.sans,
              fontSize: fs - 1,
              color: Iluminasi.ivoryMuted,
            ),
          ),
          Text(
            next.nama,
            style: TextStyle(
              fontFamily: Iluminasi.serif,
              fontSize: fs + 3,
              fontWeight: FontWeight.w700,
              color: Iluminasi.ivory,
              height: 1.1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(width: 10),
          FixedDigits(
            _fmtSisa(next.sisa),
            style: TextStyle(
              fontFamily: Iluminasi.serif,
              fontSize: fs + 3,
              fontWeight: FontWeight.w700,
              color: activeColor,
              height: 1.1,
            ),
            digitWidth: 0.56,
            separatorWidth: 0.28,
          ),
        ],
      ),
    );
  }
}
