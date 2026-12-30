// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/zones/header_minimalis.dart
//
// Header layar Minimalis: jam besar + hitung mundur salat berikutnya
// (kiri), logo & nama masjid (tengah), tanggal Hijriah & Masehi (kanan).
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../models/display_config.dart';
import '../models/strip_info.dart' show tanggalPanjang;
import '../widgets/minimalis.dart';
import '../widgets/ornaments.dart' show FixedDigits;
import 'salat_bar_zone.dart'
    show cariSalatBerikutnya, formatSisaWaktu, salatTampil;

class HeaderMinimalis extends StatelessWidget {
  final DateTime now;
  final DisplayConfig config;
  final String tanggalHijriah;
  final String lokasi;
  final List<Map<String, dynamic>> waktuSalat;
  final double tinggi;

  /// Portrait: tiga bagian ditumpuk lebih rapat & teks lebih kecil.
  final bool ringkas;

  const HeaderMinimalis({
    super.key,
    required this.now,
    required this.config,
    required this.tanggalHijriah,
    required this.lokasi,
    required this.waktuSalat,
    required this.tinggi,
    this.ringkas = false,
  });

  String _dua(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final h = tinggi;
    final next = cariSalatBerikutnya(salatTampil(waktuSalat, config), now);

    Widget pas(Widget w, {Alignment a = Alignment.centerLeft}) =>
        FittedBox(fit: BoxFit.scaleDown, alignment: a, child: w);

    Widget jam(double h) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            pas(Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                FixedDigits(
                  '${_dua(now.hour)}:${_dua(now.minute)}',
                  style: TextStyle(
                    fontFamily: Minimalis.sans,
                    fontSize: h * 0.5,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    color: Minimalis.tinta,
                  ),
                  digitWidth: 0.62,
                  separatorWidth: 0.3,
                ),
                SizedBox(width: h * 0.05),
                FixedDigits(
                  _dua(now.second),
                  style: TextStyle(
                    fontFamily: Minimalis.sans,
                    fontSize: h * 0.2,
                    fontWeight: FontWeight.w600,
                    height: 1.0,
                    color: Minimalis.tinta,
                  ),
                ),
              ],
            )),
            if (next != null)
              pas(Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'Menuju ${next.nama} '),
                  TextSpan(
                    text: formatSisaWaktu(next.sisa),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ]),
                style: TextStyle(
                  fontFamily: Minimalis.sans,
                  fontSize: h * 0.15,
                  height: 1.2,
                  color: Minimalis.tinta,
                ),
              )),
          ],
        );

    Widget masjid(double h) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/logo_dhr_persis.png',
              height: h * 0.52,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
            SizedBox(width: h * 0.12),
            Flexible(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  pas(Text(
                    config.namaMasjid,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: Minimalis.serif,
                      fontSize: h * 0.3,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      color: Minimalis.tinta,
                    ),
                  )),
                  if (lokasi.trim().isNotEmpty)
                    pas(Text(
                      lokasi,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: Minimalis.sans,
                        fontSize: h * 0.135,
                        height: 1.3,
                        color: Minimalis.tintaRedup,
                      ),
                    )),
                ],
              ),
            ),
          ],
        );

    Widget tanggal(double h) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (tanggalHijriah.isNotEmpty)
              pas(
                Text(
                  tanggalHijriah,
                  style: TextStyle(
                    fontFamily: Minimalis.serif,
                    fontSize: h * 0.24,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: Minimalis.tinta,
                  ),
                ),
                a: Alignment.centerRight,
              ),
            pas(
              Text(
                tanggalPanjang(now),
                style: TextStyle(
                  fontFamily: Minimalis.sans,
                  fontSize: h * 0.14,
                  height: 1.3,
                  color: Minimalis.tintaRedup,
                ),
              ),
              a: Alignment.centerRight,
            ),
          ],
        );

    Widget pemisah() => Container(
          width: 1.5,
          margin:
              EdgeInsets.symmetric(horizontal: h * 0.18, vertical: h * 0.16),
          color: Minimalis.garis,
        );

    if (ringkas) {
      // Portrait: masjid di baris atas, jam & tanggal di baris bawah.
      return SizedBox(
        height: h,
        child: KartuMinimalis(
          sudut: const BorderRadius.vertical(bottom: Radius.circular(28)),
          padding: EdgeInsets.fromLTRB(h * 0.12, h * 0.06, h * 0.12, h * 0.06),
          child: Column(children: [
            Expanded(flex: 5, child: masjid(h * 0.55)),
            Container(height: 1.5, color: Minimalis.garis),
            Expanded(
              flex: 6,
              child: Row(children: [
                Expanded(child: jam(h * 0.5)),
                SizedBox(width: h * 0.1),
                Expanded(child: tanggal(h * 0.5)),
              ]),
            ),
          ]),
        ),
      );
    }

    return SizedBox(
      height: h,
      child: KartuMinimalis(
        sudut: const BorderRadius.vertical(bottom: Radius.circular(28)),
        padding: EdgeInsets.symmetric(horizontal: h * 0.32),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 3, child: jam(h)),
            pemisah(),
            Expanded(flex: 6, child: masjid(h)),
            pemisah(),
            Expanded(flex: 3, child: tanggal(h)),
          ],
        ),
      ),
    );
  }
}
