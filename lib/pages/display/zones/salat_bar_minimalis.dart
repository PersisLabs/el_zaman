// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/zones/salat_bar_minimalis.dart
//
// Bar jadwal salat layar Minimalis: kartu putih, nama Arab + Latin +
// jam besar; waktu salat berikutnya diberi blok hijau muda yang sedikit
// menonjol ke atas lengkap dengan hitung mundurnya.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../models/display_config.dart';
import '../widgets/minimalis.dart';
import '../widgets/ornaments.dart' show Iluminasi;
import 'salat_bar_zone.dart'
    show cariSalatBerikutnya, formatSisaWaktu, salatTampil;

class SalatBarMinimalis extends StatelessWidget {
  final List<Map<String, dynamic>> waktuSalat;
  final DateTime now;
  final DisplayConfig config;
  final double tinggi;

  const SalatBarMinimalis({
    super.key,
    required this.waktuSalat,
    required this.now,
    required this.config,
    required this.tinggi,
  });

  /// Tinggi blok sorot yang menonjol di atas kartu.
  static double tonjolan(double tinggi) => tinggi * 0.1;

  @override
  Widget build(BuildContext context) {
    final items = salatTampil(waktuSalat, config);
    final next = cariSalatBerikutnya(items, now);
    final t = tinggi;
    final naik = tonjolan(t);

    return SizedBox(
      height: t + naik,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            top: naik,
            child: const KartuMinimalis(
              sudut: BorderRadius.vertical(top: Radius.circular(28)),
              child: SizedBox.expand(),
            ),
          ),
          Positioned.fill(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, w) in items.indexed) ...[
                  if (i > 0)
                    Padding(
                      padding: EdgeInsets.only(
                          top: naik + t * 0.12, bottom: t * 0.12),
                      child: Container(
                        width: 1.5,
                        color: (i == next?.index || i - 1 == next?.index)
                            ? Colors.transparent
                            : Minimalis.garis,
                      ),
                    ),
                  Expanded(
                    child: _Sel(
                      nama: w['nama'] as String,
                      jam: w['jam'] as String,
                      sisa: i == next?.index ? next!.sisa : null,
                      tinggi: t,
                      naik: naik,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Sel extends StatelessWidget {
  final String nama;
  final String jam;
  final Duration? sisa;
  final double tinggi;
  final double naik;

  const _Sel({
    required this.nama,
    required this.jam,
    required this.sisa,
    required this.tinggi,
    required this.naik,
  });

  @override
  Widget build(BuildContext context) {
    final t = tinggi;
    final sorot = sisa != null;
    final arab = Iluminasi.arabOf(nama);

    Widget pas(Widget w) => FittedBox(fit: BoxFit.scaleDown, child: w);

    final isi = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (arab != null)
          pas(Text(
            arab,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: Minimalis.serif,
              fontSize: t * 0.16,
              height: 1.25,
              color: Minimalis.tinta,
            ),
          )),
        pas(Text(
          nama,
          style: TextStyle(
            fontFamily: Minimalis.sans,
            fontSize: t * 0.12,
            fontWeight: sorot ? FontWeight.w600 : FontWeight.w400,
            height: 1.2,
            color: Minimalis.tinta,
          ),
        )),
        pas(Text(
          jam,
          style: TextStyle(
            fontFamily: Minimalis.sans,
            fontSize: t * 0.3,
            fontWeight: FontWeight.w700,
            height: 1.15,
            color: Minimalis.tinta,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        )),
        if (sorot)
          pas(Text(
            '-${formatSisaWaktu(sisa!)}',
            style: TextStyle(
              fontFamily: Minimalis.sans,
              fontSize: t * 0.11,
              fontWeight: FontWeight.w600,
              height: 1.1,
              color: Minimalis.tinta,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          )),
      ],
    );

    if (!sorot) {
      return Padding(
        padding: EdgeInsets.fromLTRB(4, naik + t * 0.04, 4, t * 0.04),
        child: isi,
      );
    }
    return Container(
      margin: EdgeInsets.symmetric(horizontal: t * 0.02),
      padding: EdgeInsets.fromLTRB(4, t * 0.04, 4, t * 0.04),
      decoration: const BoxDecoration(
        color: Minimalis.sorot,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: isi,
    );
  }
}
