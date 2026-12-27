// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/widgets/analog_clock_widget.dart
// Jam analog bertema kayu + aksen islami (CustomPainter).
// ═══════════════════════════════════════════════════════════════════

import 'dart:math';
import 'package:flutter/material.dart';

class AnalogClockWidget extends StatelessWidget {
  final DateTime now;
  final Color accentColor;
  final Color faceColor;

  const AnalogClockWidget({
    super.key,
    required this.now,
    required this.accentColor,
    this.faceColor = const Color(0xFF5C3A21),
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _ClockPainter(
            now: now, accentColor: accentColor, faceColor: faceColor),
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  final DateTime now;
  final Color accentColor;
  final Color faceColor;

  // ── Warna khusus jarum — jam & menit sengaja BEDA warna. ──
  // Jarum jam: MERAH MARUN (sebelumnya coklat tua/nyaris hitam).
  // Jarum menit: gold/krem hangat, beda jelas dari jarum jam.
  static const _hourHandColor = Color(0xFF800000); // merah marun
  static const _minuteHandColor = Color(0xFFE0B463);
  // Warna tick/angka — krem hangat (bukan putih polos) supaya
  // senada dengan tema kayu.
  static const _creamText = Color(0xFFF3E4C8);

  _ClockPainter(
      {required this.now, required this.accentColor, required this.faceColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;

    // ── Wajah jam: gradient coklat kayu (lebih terang di tengah, ──
    // gelap di tepi).
    final woodLight = _lighten(faceColor, 0.22);
    final facePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          woodLight.withValues(alpha: 0.95),
          faceColor.withValues(alpha: 0.98),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, facePaint);

    // ── Cincin serat kayu: HANYA SATU lingkaran utuh, persis ──
    // menyentuh ujung dalam tick jam (garis putih per 5 menit,
    // yaitu tick yang inner-nya di radius-16) — bukan lagi
    // kumpulan busur acak seperti sebelumnya.
    _drawWoodGrain(canvas, center, radius);

    // ── Aksen islami: cincin ornamen kecil + motif bintang 12 ──
    // di tengah, samar di belakang jarum.
    _drawIslamicAccents(canvas, center, radius);

    // ── Border luar ──
    canvas.drawCircle(
      center,
      radius - 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = accentColor.withValues(alpha: 0.7),
    );

    // ── Tick menit (60) + tick jam (12, lebih tebal) ──
    for (int i = 0; i < 60; i++) {
      final isHourTick = i % 5 == 0;
      final angle = (i * 6) * pi / 180;
      final outer = radius - 6;
      final inner = isHourTick ? radius - 16 : radius - 11;
      final p1 =
          center + Offset(cos(angle - pi / 2), sin(angle - pi / 2)) * outer;
      final p2 =
          center + Offset(cos(angle - pi / 2), sin(angle - pi / 2)) * inner;
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = isHourTick ? 2.4 : 1
          ..color = _creamText.withValues(alpha: isHourTick ? 0.85 : 0.35),
      );
    }

    // ── Angka 12, 3, 6, 9 ──
    for (final h in [12, 3, 6, 9]) {
      final angle = (h * 30) * pi / 180;
      final pos = center +
          Offset(cos(angle - pi / 2), sin(angle - pi / 2)) * (radius - 30);
      final tp = TextPainter(
        text: TextSpan(
          text: '$h',
          style: TextStyle(
            color: _creamText.withValues(alpha: 0.9),
            fontSize: radius * 0.16,
            fontWeight: FontWeight.bold,
            fontFamily: 'Inter',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }

    // ── Jarum jam/menit/detik ──
    final hour = now.hour % 12 + now.minute / 60.0;
    final minute = now.minute + now.second / 60.0;
    final second = now.second.toDouble();

    // Jam: MERAH MARUN — beda warna dari jarum menit.
    _drawHand(
        canvas, center, (hour / 12) * 2 * pi, radius * 0.5, 5, _hourHandColor);
    // Menit: gold/krem hangat — sengaja beda dari jarum jam.
    _drawHand(canvas, center, (minute / 60) * 2 * pi, radius * 0.72, 3.5,
        _minuteHandColor);
    // Detik: tetap pakai accentColor (mengikuti tema aktif).
    _drawHand(canvas, center, (second / 60) * 2 * pi, radius * 0.78, 1.6,
        accentColor);

    // ── Titik tengah ──
    canvas.drawCircle(center, 5, Paint()..color = accentColor);
    canvas.drawCircle(center, 2, Paint()..color = _creamText);
  }

  /// Satu lingkaran utuh (bukan lagi kumpulan busur acak) — radiusnya
  /// disamakan dengan ujung dalam tick jam (radius-16, sama seperti
  /// perhitungan `inner` untuk isHourTick di loop tick), sehingga
  /// lingkaran ini PERSIS menyentuh bagian bawah/ujung dalam garis
  /// putih per 5 menit itu.
  void _drawWoodGrain(Canvas canvas, Offset center, double radius) {
    final grainDark = _darken(faceColor, 0.18);
    final ringRadius = radius - 16;
    canvas.drawCircle(
      center,
      ringRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = grainDark.withValues(alpha: 0.18),
    );
  }

  /// Aksen islami: cincin kecil motif "bintang" di 8 titik non-kardinal
  /// (menghindari posisi angka 12/3/6/9), + motif bintang 12 sudut di
  /// tengah, samar di balik jarum supaya muka jam terasa berornamen
  /// tanpa ramai.
  void _drawIslamicAccents(Canvas canvas, Offset center, double radius) {
    final goldFaint = accentColor.withValues(alpha: 0.35);

    // ── Motif bintang 12 sudut di tengah (di belakang jarum) ──
    final starRadius = radius * 0.34;
    _drawTwelvePointStar(
        canvas,
        center,
        starRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = accentColor.withValues(alpha: 0.22));

    // ── 8 motif bintang kecil di posisi 1,2,4,5,7,8,10,11 (jam) — ──
    // sengaja skip 12,3,6,9 supaya tidak bentrok dengan angka.
    const hourSlots = [1, 2, 4, 5, 7, 8, 10, 11];
    for (final h in hourSlots) {
      final angle = (h * 30) * pi / 180;
      final pos = center +
          Offset(cos(angle - pi / 2), sin(angle - pi / 2)) * (radius * 0.62);
      _drawSmallStar(canvas, pos, radius * 0.045, Paint()..color = goldFaint);
    }
  }

  /// Bintang 12 sudut — dibentuk dari TIGA bujur sangkar bertumpuk,
  /// masing-masing digeser rotasi 30° satu sama lain (0°, 30°, 60°).
  /// Karena tiap bujur sangkar punya 4 sudut dan simetri berulang tiap
  /// 90°, tiga bujur sangkar yang digeser 30° menghasilkan 12 sudut
  /// yang tersebar rata setiap 30° — menggantikan bintang 8 sudut
  /// (rub' el hizb, dua bujur sangkar) sebelumnya.
  void _drawTwelvePointStar(
      Canvas canvas, Offset center, double r, Paint paint) {
    Path squareAt(double rotationDeg) {
      final path = Path();
      for (int i = 0; i < 4; i++) {
        final angle = (rotationDeg + i * 90) * pi / 180;
        final p = center + Offset(cos(angle), sin(angle)) * r;
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      return path;
    }

    canvas.drawPath(squareAt(-90), paint);
    canvas.drawPath(squareAt(-60), paint);
    canvas.drawPath(squareAt(-30), paint);
  }

  /// Bintang kecil 4 sudut (diamond ganda tipis) untuk aksen ring.
  void _drawSmallStar(Canvas canvas, Offset pos, double r, Paint paint) {
    final path = Path();
    path.moveTo(pos.dx, pos.dy - r);
    path.lineTo(pos.dx + r * 0.35, pos.dy - r * 0.35);
    path.lineTo(pos.dx + r, pos.dy);
    path.lineTo(pos.dx + r * 0.35, pos.dy + r * 0.35);
    path.lineTo(pos.dx, pos.dy + r);
    path.lineTo(pos.dx - r * 0.35, pos.dy + r * 0.35);
    path.lineTo(pos.dx - r, pos.dy);
    path.lineTo(pos.dx - r * 0.35, pos.dy - r * 0.35);
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawHand(Canvas canvas, Offset center, double angle, double length,
      double width, Color color) {
    final end =
        center + Offset(cos(angle - pi / 2), sin(angle - pi / 2)) * length;
    canvas.drawLine(
      center,
      end,
      Paint()
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  Color _lighten(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  bool shouldRepaint(covariant _ClockPainter old) => old.now != now;
}
