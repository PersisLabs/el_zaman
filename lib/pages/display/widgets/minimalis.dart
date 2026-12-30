// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/widgets/minimalis.dart
//
// Palet & kartu layar Minimalis (issue #66/#68): kartu putih bersih di
// atas foto masjid, tinta gelap, aksen hijau toska. Terbaca dari jauh:
// kontras tinggi, angka besar, tanpa ornamen.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

class Minimalis {
  Minimalis._();

  static const kartu = Color(0xF7FFFFFF);
  static const tinta = Color(0xFF14211B);
  static const tintaRedup = Color(0xFF4F5D56);
  static const garis = Color(0xFFD9CFB8);

  /// Hijau toska: pita teks berjalan & aksen.
  static const toska = Color(0xFF1C7A69);
  static const toskaTua = Color(0xFF13594C);

  /// Sorot waktu salat berikutnya.
  static const sorot = Color(0xFFCDE8DC);

  /// Hitung mundur di strip & kotak.
  static const emas = Color(0xFF8C6A1F);

  static const gerhanaBulan = Color(0xFF7A3E96);
  static const gerhanaMatahari = Color(0xFF94560A);
  static const peringatan = Color(0xFFB3261E);

  static const sans = 'Poppins';
  static const serif = 'Amiri';

  static const bayangan = [
    BoxShadow(color: Color(0x26000000), blurRadius: 18, offset: Offset(0, 4)),
  ];
}

/// Kartu putih membulat. [sudut] mengatur sudut mana yang membulat
/// (header hanya membulat di bawah, bar jadwal hanya di atas).
class KartuMinimalis extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius sudut;

  const KartuMinimalis({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.sudut = const BorderRadius.all(Radius.circular(22)),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Minimalis.kartu,
        borderRadius: sudut,
        boxShadow: Minimalis.bayangan,
      ),
      child: child,
    );
  }
}
