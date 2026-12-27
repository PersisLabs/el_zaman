import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/display_config.dart';
import '../widgets/analog_clock_widget.dart';

class SalatSidebarZone extends StatelessWidget {
  final List<Map<String, dynamic>> waktuSalat;
  final DateTime now;
  final DisplayConfig config;
  final double width; // lebar dasar sidebar (belum termasuk tonjolan)

  const SalatSidebarZone({
    super.key,
    required this.waktuSalat,
    required this.now,
    required this.config,
    required this.width,
  });

  static const _iconMap = {
    'Subuh': Icons.wb_twilight,
    'Syuruk': Icons.wb_sunny_outlined,
    'Duha': Icons.wb_sunny,
    'Zuhur': Icons.light_mode,
    'Asar': Icons.brightness_5,
    'Magrib': Icons.wb_twilight,
    'Isya': Icons.nightlight_round,
    'Akhir Isya': Icons.bedtime_outlined,
  };

  // ── Palet hijau lembut untuk sidebar (khusus zona ini, TIDAK ──
  // menyentuh th.surface/th.activeColor global supaya zona lain
  // tidak ikut berubah warna). Silakan sesuaikan nilai HEX ini
  // sampai pas dengan selera Antum.
  static const _greenTop = Color(0xFF2F6F5C); // hijau lembut terang (atas)
  static const _greenBottom = Color(0xFF12312A); // hijau tua (bawah/shadow)
  static const _glowGreen = Color(0xFF6FEFC0); // hijau terang utk efek glow
  static const _textSoft = Color(0xFFE9FBF3); // putih kehijauan (teks inaktif)
  static const _iconSoft = Color(0xFFBFEEDD); // hijau pastel (ikon inaktif)

  DateTime? _parseJam(String jam) {
    try {
      final p = jam.split(':');
      if (p.length != 2) return null;
      return DateTime(
          now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
    } catch (_) {
      return null;
    }
  }

  Map<int, bool> _computeAktifMap() {
    final result = <int, bool>{};
    if (waktuSalat.isEmpty) return result;
    for (int i = 0; i < waktuSalat.length; i++) {
      final waktu = _parseJam(waktuSalat[i]['jam'] as String);
      if (waktu == null) {
        result[i] = false;
        continue;
      }
      final isLast = i == waktuSalat.length - 1;
      final nextRaw = isLast
          ? _parseJam(waktuSalat.first['jam'] as String)
          : _parseJam(waktuSalat[i + 1]['jam'] as String);
      bool aktif;
      if (nextRaw == null) {
        aktif = now.isAfter(waktu);
      } else {
        final nextJam = nextRaw.isAfter(waktu)
            ? nextRaw
            : nextRaw.add(const Duration(days: 1));
        aktif = now.isAfter(waktu) && now.isBefore(nextJam);
      }
      result[i] = aktif;
    }
    return result;
  }

  List<Map<String, dynamic>> get _filteredSalat {
    if (waktuSalat.isEmpty) return [];
    return waktuSalat.where((w) {
      final nama = w['nama'] as String;
      if (nama == 'Syuruk' && !config.showSyuruk) return false;
      if (nama == 'Duha' && !config.showDuha) return false;
      if (nama == 'Akhir Isya' && !config.showAkhirIsya) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredSalat;
    final aktifMap = _computeAktifMap();

    // ── Parameter kurva (tidak berubah dari sebelumnya) ──
    final bulge = width * 0.18;
    final maxWidth = width + bulge;
    final clockDiameter = width * 1.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalHeight = constraints.maxHeight;
        final clockTop = (totalHeight - clockDiameter) / 2;
        final peakY = totalHeight / 2;
        final sigma = clockDiameter * 1.0;
        const curveExponent = 3.3;

        final curveParams = _CurveParams(
          baseWidth: width,
          bulge: bulge,
          peakY: peakY,
          sigma: sigma,
          exponent: curveExponent,
        );

        return SizedBox(
          width: maxWidth,
          height: totalHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // ── LAPISAN 1: Shadow (bayangan) di belakang SELURUH ──
              // bentuk sidebar, sedikit digeser ke kanan-bawah &
              // di-blur, supaya sidebar terasa "mengambang" di atas
              // background — efek 3D paling dasar.
              CustomPaint(
                size: Size(maxWidth, totalHeight),
                painter: _SidebarShadowPainter(
                  params: curveParams,
                  offset: const Offset(5, 6),
                  blurSigma: 10,
                  color: Colors.black.withValues(alpha: 0.45),
                ),
              ),

              // ── LAPISAN 2: Bentuk sidebar itu sendiri, diisi ──
              // gradient hijau lembut (bukan warna flat) supaya
              // terlihat seperti kaca/glossy — dari terang di atas
              // ke gelap di bawah.
              ClipPath(
                clipper: _SidebarCurveClipper(curveParams),
                child: SizedBox(
                  width: maxWidth,
                  height: totalHeight,
                  child: Stack(
                    children: [
                      // Backdrop gradient hijau — dasar dari semua baris.
                      Container(
                        width: maxWidth,
                        height: totalHeight,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [_greenTop, _greenBottom],
                          ),
                        ),
                      ),
                      // Baris-baris konten — baris TIDAK aktif dibiarkan
                      // transparan supaya gradient hijau di belakangnya
                      // tetap terlihat; baris AKTIF tetap solid pakai
                      // th.activeColor (gold) supaya kontras jelas.
                      Column(
                        children: items.map((w) {
                          final originalIndex = waktuSalat.indexOf(w);
                          final aktif = aktifMap[originalIndex] ?? false;
                          final nama = w['nama'] as String;
                          final jam = w['jam'] as String;

                          return Expanded(
                            child: Container(
                              width: maxWidth,
                              decoration: BoxDecoration(
                                color: aktif
                                    ? DisplayThemeModeExt.gold
                                    : Colors.transparent,
                                // Garis pembatas tipis antar-baris —
                                // menambah kesan "terukir"/3D lembut.
                                border: Border(
                                  bottom: BorderSide(
                                    color: Colors.black
                                        .withValues(alpha: aktif ? 0.0 : 0.18),
                                    width: 1,
                                  ),
                                ),
                              ),
                              padding:
                                  const EdgeInsets.only(left: 16, right: 8),
                              alignment: Alignment.centerLeft,
                              // ── FittedBox: konten (icon+nama+jam) ──
                              // otomatis menyusut mengikuti tinggi slot
                              // yang tersedia, supaya TIDAK overflow di
                              // layar/tinggi apa pun.
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: SizedBox(
                                  width: width - 24,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // ── Warna ikon: gold->hitam saat ──
                                      // aktif (kontras di atas gold),
                                      // hijau pastel lembut saat tidak
                                      // aktif (menyatu dengan gradient).
                                      Icon(_iconMap[nama] ?? Icons.access_time,
                                          color: aktif
                                              ? Colors.black87
                                              : _iconSoft,
                                          size: 20),
                                      const SizedBox(width: 10),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(nama,
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 12,
                                                fontWeight: aktif
                                                    ? FontWeight.w700
                                                    : FontWeight.w400,
                                                color: aktif
                                                    ? Colors.black87
                                                    : _textSoft.withValues(
                                                        alpha: 0.75),
                                                height: 1.1,
                                              )),
                                          Text(jam,
                                              style: TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 26,
                                                fontWeight: FontWeight.bold,
                                                color: aktif
                                                    ? Colors.black
                                                    : _textSoft,
                                                height: 1.05,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures()
                                                ],
                                              )),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),

              // ── LAPISAN 3: GLOW + garis tepi permanen di sepanjang ──
              // kurva. Glow (blur lebar, warna hijau terang) digambar
              // dulu, baru garis tegas (crisp) di atasnya — jadi efek
              // "menyala" tapi tepinya tetap jelas & simetris.
              Positioned.fill(
                child: CustomPaint(
                  painter: _SidebarCurveStrokePainter(
                    params: curveParams,
                    glowColor: _glowGreen.withValues(alpha: 0.55),
                    glowWidth: 12,
                    glowBlurSigma: 6,
                    lineColor: _glowGreen.withValues(alpha: 0.95),
                    lineWidth: 1.0,
                  ),
                ),
              ),

              // ── Jam analog: backdrop lingkaran SOLID + shadow & glow ──
              // di tepinya, supaya terasa "mengambang" (3D), bukan
              // menempel rata di atas sidebar.
              Positioned(
                left: width - clockDiameter * 0.25,
                top: clockTop,
                child: SizedBox(
                  width: clockDiameter,
                  height: clockDiameter,
                  child: Stack(
                    children: [
                      Container(
                        width: clockDiameter,
                        height: clockDiameter,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              Colors.white, // dulu navy gelap, sekarang putih
                          boxShadow: [
                            // Shadow gelap di bawah — kesan mengambang.
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 20,
                              spreadRadius: 1,
                              offset: const Offset(0, 8),
                            ),
                            // Glow hijau lembut menyusuri tepi lingkaran,
                            // senada dengan glow kurva sidebar.
                            BoxShadow(
                              color: _glowGreen.withValues(alpha: 0.35),
                              blurRadius: 22,
                              spreadRadius: -2,
                            ),
                          ],
                        ),
                      ),
                      AnalogClockWidget(
                          now: now, accentColor: DisplayThemeModeExt.gold),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Kumpulan parameter kurva — dibungkus satu class supaya gampang
/// dioper ke clipper, shadow painter, dan stroke painter tanpa
/// menulis ulang daftar parameter yang sama berkali-kali.
class _CurveParams {
  final double baseWidth;
  final double bulge;
  final double peakY;
  final double sigma;
  final double exponent;

  const _CurveParams({
    required this.baseWidth,
    required this.bulge,
    required this.peakY,
    required this.sigma,
    required this.exponent,
  });

  double xAt(double y) {
    final t = ((y - peakY) / sigma).abs();
    return baseWidth + bulge * math.exp(-math.pow(t, exponent));
  }

  bool sameAs(_CurveParams o) =>
      baseWidth == o.baseWidth &&
      bulge == o.bulge &&
      peakY == o.peakY &&
      sigma == o.sigma &&
      exponent == o.exponent;
}

/// Membangun path GARIS (belum ditutup) sepanjang kurva — dipakai untuk
/// stroke/glow. Dipisah dari path AREA (clip/shadow) karena bentuknya
/// beda: garis cuma sepanjang kurva, area sampai menutup ke sisi kiri.
Path _buildCurveLinePath(Size size, _CurveParams p) {
  final path = Path();
  const steps = 80;
  for (int i = 0; i <= steps; i++) {
    final y = size.height * i / steps;
    final x = p.xAt(y);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  return path;
}

/// Membangun path AREA penuh (sama seperti yang dipakai clipper) —
/// dipakai juga oleh shadow painter supaya bayangannya PERSIS
/// mengikuti bentuk sidebar yang sebenarnya.
Path _buildCurveAreaPath(Size size, _CurveParams p) {
  final path = Path();
  path.moveTo(0, 0);
  const steps = 80;
  for (int i = 0; i <= steps; i++) {
    final y = size.height * i / steps;
    final x = p.xAt(y);
    path.lineTo(x, y);
  }
  path.lineTo(0, size.height);
  path.close();
  return path;
}

class _SidebarCurveClipper extends CustomClipper<Path> {
  final _CurveParams params;
  _SidebarCurveClipper(this.params);

  @override
  Path getClip(Size size) => _buildCurveAreaPath(size, params);

  @override
  bool shouldReclip(covariant _SidebarCurveClipper old) =>
      !old.params.sameAs(params);
}

/// Menggambar bayangan (shadow) di belakang seluruh bentuk sidebar:
/// area yang sama dengan clip, digeser sedikit (offset) & di-blur,
/// supaya sidebar terlihat sedikit "terangkat"/mengambang di atas
/// background — bukan menempel rata seperti sebelumnya.
class _SidebarShadowPainter extends CustomPainter {
  final _CurveParams params;
  final Offset offset;
  final double blurSigma;
  final Color color;

  _SidebarShadowPainter({
    required this.params,
    required this.offset,
    required this.blurSigma,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildCurveAreaPath(size, params).shift(offset);
    final paint = Paint()
      ..color = color
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blurSigma);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SidebarShadowPainter old) =>
      !old.params.sameAs(params) ||
      old.offset != offset ||
      old.blurSigma != blurSigma ||
      old.color != color;
}

/// Menggambar garis tepi kurva DUA lapis:
///  1) glow — garis lebar & di-blur (efek menyala/neon lembut)
///  2) line — garis tegas tipis di atasnya (supaya tepinya tetap jelas)
/// Keduanya pakai path yang sama persis dengan clipper (via _CurveParams
/// yang sama), jadi dijamin menempel pas di tepi bentuk, simetris atas-
/// bawah, dan tidak tergantung baris mana yang sedang aktif.
class _SidebarCurveStrokePainter extends CustomPainter {
  final _CurveParams params;
  final Color glowColor;
  final double glowWidth;
  final double glowBlurSigma;
  final Color lineColor;
  final double lineWidth;

  _SidebarCurveStrokePainter({
    required this.params,
    required this.glowColor,
    required this.glowWidth,
    required this.glowBlurSigma,
    required this.lineColor,
    required this.lineWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildCurveLinePath(size, params);

    // Lapis 1: glow (lebar, blur)
    final glowPaint = Paint()
      ..color = glowColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = glowWidth
      ..strokeCap = StrokeCap.round
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, glowBlurSigma);
    canvas.drawPath(path, glowPaint);

    // Lapis 2: garis tegas di atas glow
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _SidebarCurveStrokePainter old) =>
      !old.params.sameAs(params) ||
      old.glowColor != glowColor ||
      old.glowWidth != glowWidth ||
      old.glowBlurSigma != glowBlurSigma ||
      old.lineColor != lineColor ||
      old.lineWidth != lineWidth;
}
