// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/widgets/ornaments.dart
//
// Elemen visual "iluminasi mushaf" (tazhib) yang dipakai bersama oleh
// semua template display: palet emas daun, bintang segi delapan
// (khatam), garis emas yang memudar di ujung, bingkai garis ganda,
// dan nama waktu salat dalam aksara Arab.
//
// Prinsip: ornamen dipakai seperlunya — sebagai penanda struktur
// (pemisah, bingkai, waktu aktif), bukan hiasan di setiap sudut.
// ═══════════════════════════════════════════════════════════════════

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Token warna & tipografi iluminasi.
abstract final class Iluminasi {
  /// Emas daun — aksen utama ornamen.
  static const Color gold = Color(0xFFC9A54C);

  /// Sorot emas — untuk teks emas di atas latar gelap.
  static const Color goldLight = Color(0xFFE8CF8A);

  /// Emas tua — garis bingkai bagian dalam.
  static const Color goldDeep = Color(0xFF8C6D2C);

  /// Gading — pengganti putih murni untuk teks utama, lebih hangat.
  static const Color ivory = Color(0xFFF5EEDC);

  /// Gading redup — teks sekunder.
  static const Color ivoryMuted = Color(0xB3F5EEDC);

  /// Gading samar — teks tersier / label kecil.
  static const Color ivoryFaint = Color(0x80F5EEDC);

  // ── Tema terang ──────────────────────────────────────────────
  /// Tinta hijau-hitam untuk teks utama di atas pita gading.
  static const Color tinta = Color(0xFF1B2A21);

  /// Tinta redup — teks sekunder di atas pita gading.
  static const Color tintaRedup = Color(0xFF4F5B52);

  /// Tinta samar — label kecil di atas pita gading.
  static const Color tintaSamar = Color(0xFF7A8379);

  /// Hijau zamrud — nama masjid & kartu konten di tema terang.
  static const Color hijau = Color(0xFF0F3D24);

  /// Pita gading tembus pandang (header & jadwal tema terang).
  static const Color pitaGading = Color(0xF0FBF7EC);

  /// Kartu konten tema terang: zamrud pekat di atas foto/latar gading.
  static const Color kartuZamrud = Color(0xE60F3D24);

  /// Font Naskh klasik dengan pasangan Latin serif.
  static const String serif = 'Amiri';

  /// Font sans untuk teks kecil & keterangan.
  static const String sans = 'Poppins';

  /// Nama waktu salat dalam aksara Arab (berharakat seperlunya).
  static const Map<String, String> namaArab = {
    'Subuh': 'الصُّبْح',
    'Syuruk': 'الشُّرُوق',
    'Duha': 'الضُّحَى',
    'Zuhur': 'الظُّهْر',
    'Jumat': 'الجُمُعَة',
    'Asar': 'العَصْر',
    'Magrib': 'المَغْرِب',
    'Isya': 'العِشَاء',
    'Akhir Isya': 'آخِر العِشَاء',
  };

  static String? arabOf(String nama) => namaArab[nama];
}

/// Warna pita header & jadwal sesuai tema: gading bertinta hijau tua
/// untuk tema terang, tinta pekat bertulisan gading untuk tema gelap.
class PaletPita {
  final bool terang;
  const PaletPita(this.terang);

  Color get tinta => terang ? Iluminasi.tinta : Iluminasi.ivory;
  Color get tintaRedup => terang ? Iluminasi.tintaRedup : Iluminasi.ivoryMuted;
  Color get tintaSamar => terang ? Iluminasi.tintaSamar : Iluminasi.ivoryFaint;

  /// Teks beraksen emas (tanggal Hijriah, kaligrafi nama salat).
  Color get emas => terang ? Iluminasi.goldDeep : Iluminasi.goldLight;

  /// Nama masjid.
  Color get judul => terang ? Iluminasi.hijau : Iluminasi.goldLight;
}

// ─── Bintang segi delapan (khatam / rub el hizb) ───────────────────

/// Bintang segi delapan dari dua bujur sangkar yang saling diputar 45°.
class KhatamStar extends StatelessWidget {
  final double size;
  final Color color;

  /// true → bintang diisi; false → hanya garis.
  final bool filled;

  const KhatamStar({
    super.key,
    this.size = 10,
    this.color = Iluminasi.gold,
    this.filled = true,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _KhatamPainter(color, filled)),
      );
}

class _KhatamPainter extends CustomPainter {
  final Color color;
  final bool filled;

  _KhatamPainter(this.color, this.filled);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final path = Path();
    // 16 titik: bergantian sudut luar & lekuk dalam.
    const points = 16;
    final inner = r * 0.76;
    for (var i = 0; i < points; i++) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final rad = i.isEven ? r : inner;
      final p = c + Offset(math.cos(angle) * rad, math.sin(angle) * rad);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, r * 0.12);
    canvas.drawPath(path, paint);
    if (filled) {
      // Titik tengah gelap agar bintang tidak terlihat seperti gumpalan.
      canvas.drawCircle(
          c, r * 0.22, Paint()..color = Colors.black.withValues(alpha: 0.35));
    }
  }

  @override
  bool shouldRepaint(_KhatamPainter old) =>
      old.color != color || old.filled != filled;
}

// ─── Garis emas yang memudar di kedua ujung ────────────────────────

/// Garis horizontal tipis yang memudar ke transparan di kedua ujung,
/// opsional dengan bintang segi delapan di tengah.
class GoldRule extends StatelessWidget {
  final bool star;
  final double starSize;
  final Color color;
  final double thickness;

  const GoldRule({
    super.key,
    this.star = true,
    this.starSize = 8,
    this.color = Iluminasi.gold,
    this.thickness = 1,
  });

  @override
  Widget build(BuildContext context) {
    Widget line(bool fadeLeft) => Expanded(
          child: Container(
            height: thickness,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: fadeLeft
                    ? [color.withValues(alpha: 0), color]
                    : [color, color.withValues(alpha: 0)],
              ),
            ),
          ),
        );

    if (!star) {
      return SizedBox(
        height: thickness,
        child: Row(children: [line(true), line(false)]),
      );
    }
    return Row(children: [
      line(true),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: starSize * 0.6),
        child: KhatamStar(size: starSize, color: color),
      ),
      line(false),
    ]);
  }
}

/// Garis vertikal tipis yang memudar di kedua ujung — pemisah kolom.
class GoldRuleVertical extends StatelessWidget {
  final Color color;
  final double thickness;

  const GoldRuleVertical({
    super.key,
    this.color = Iluminasi.gold,
    this.thickness = 1,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: thickness,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0),
              color,
              color.withValues(alpha: 0),
            ],
          ),
        ),
      );
}

// ─── Bingkai iluminasi (garis ganda + sudut berlian) ───────────────

/// Bingkai ala halaman mushaf: garis luar emas, garis dalam emas tua
/// yang menjorok, dan berlian kecil di keempat sudut.
class IlluminatedFrame extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color? fill;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// Tampilkan berlian di sudut. Matikan untuk bingkai kecil.
  final bool corners;

  const IlluminatedFrame({
    super.key,
    required this.child,
    this.color = Iluminasi.gold,
    this.fill,
    this.radius = 6,
    this.padding = const EdgeInsets.all(14),
    this.corners = true,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _FramePainter(color, radius, corners),
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radius),
        ),
        padding: padding,
        child: child,
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  final Color color;
  final double radius;
  final bool corners;

  _FramePainter(this.color, this.radius, this.corners);

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final inner = Paint()
      ..color = color.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final r1 = Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r1, Radius.circular(radius)), outer);
    final r2 = r1.deflate(4);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r2, Radius.circular(math.max(0, radius - 3))),
        inner);

    if (!corners) return;
    final d = Paint()..color = color;
    const s = 3.5;
    for (final p in [
      r1.topLeft,
      r1.topRight,
      r1.bottomLeft,
      r1.bottomRight,
    ]) {
      final o = Offset(
        p.dx < size.width / 2 ? radius * 0.3 : -radius * 0.3,
        p.dy < size.height / 2 ? radius * 0.3 : -radius * 0.3,
      );
      final q = p + o;
      final path = Path()
        ..moveTo(q.dx, q.dy - s)
        ..lineTo(q.dx + s, q.dy)
        ..lineTo(q.dx, q.dy + s)
        ..lineTo(q.dx - s, q.dy)
        ..close();
      canvas.drawPath(path, d);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.color != color || old.radius != radius || old.corners != corners;
}

// ─── Teks angka lebar-tetap ────────────────────────────────────────

/// Menampilkan string angka (mis. jam "12:34:56") dengan setiap digit
/// di kotak lebar-tetap, sehingga font tanpa angka tabular pun tidak
/// "bergoyang" saat digit berganti setiap detik.
class FixedDigits extends StatelessWidget {
  final String text;
  final TextStyle style;

  /// Lebar kotak digit relatif terhadap fontSize.
  final double digitWidth;

  /// Lebar kotak pemisah (":" / ".") relatif terhadap fontSize.
  final double separatorWidth;

  const FixedDigits(
    this.text, {
    super.key,
    required this.style,
    this.digitWidth = 0.6,
    this.separatorWidth = 0.32,
  });

  @override
  Widget build(BuildContext context) {
    final fs = style.fontSize ?? 14;
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        for (final ch in text.characters)
          SizedBox(
            width:
                (RegExp(r'\d').hasMatch(ch) ? digitWidth : separatorWidth) * fs,
            child: Text(
              ch,
              textAlign: TextAlign.center,
              style: style,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
              ),
            ),
          ),
      ],
    );
  }
}

/// Latar halaman: warna tema + cahaya lembut dari atas (seperti lampu
/// mihrab) + vinyet halus di tepi.
class MihrabGlow extends StatelessWidget {
  final Color base;
  final Color glow;

  const MihrabGlow({super.key, required this.base, required this.glow});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: base,
          gradient: RadialGradient(
            center: const Alignment(0, -1.1),
            radius: 1.3,
            colors: [glow, base],
            stops: const [0, 0.85],
          ),
        ),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 1.2,
              colors: [Color(0x00000000), Color(0x59000000)],
              stops: [0.6, 1],
            ),
          ),
        ),
      );
}
