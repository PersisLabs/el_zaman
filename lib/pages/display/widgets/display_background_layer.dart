// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/widgets/display_background_layer.dart
//
// Latar belakang halaman display: foto masjid (kalau dipilih di
// pengaturan) atau warna solid + pola islami transparan tipis.
// Dipakai baik sebagai layer GLOBAL (Klasik/Portrait, dipasang
// langsung dari display_page.dart) maupun secara LOKAL di dalam
// kolom konten template Sidebar & Jam — makanya sengaja dipisah jadi
// widget sendiri, bukan method privat di salah satu file template.
// ═══════════════════════════════════════════════════════════════════

import 'dart:io';
import 'package:flutter/material.dart';
import '../models/display_config.dart';
import 'ornaments.dart';

class DisplayBackgroundLayer extends StatelessWidget {
  final DisplayConfig config;
  final Color pageBgColor;

  const DisplayBackgroundLayer({
    super.key,
    required this.config,
    required this.pageBgColor,
  });

  /// Foto (bawaan atau pilihan pengguna) dengan lapisan peredup.
  ///
  /// Tema gelap: lapisan hitam agar teks gading tetap terbaca. Tema
  /// terang: foto dibiarkan cerah — pita header/jadwal & kartu konten
  /// sudah pekat sendiri, jadi foto cukup diberi kabut tipis.
  Widget _foto(ImageProvider gambar) {
    final terang = config.theme.isLight;
    return Positioned.fill(
      child: Stack(fit: StackFit.expand, children: [
        Image(
          image: gambar,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => ColoredBox(color: pageBgColor),
        ),
        ColoredBox(
          color: terang
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.45),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (config.background == DisplayBackground.fotoBawaan) {
      return _foto(AssetImage(config.latarBawaan.asset));
    }
    if (config.background == DisplayBackground.photoMasjid &&
        config.backgroundImagePath != null) {
      return _foto(FileImage(File(config.backgroundImagePath!)));
    }

    // Cahaya mihrab hanya untuk latar warna tema; latar lain (mis. hitam
    // solid di template Sidebar & Jam) tetap polos.
    final useGlow = pageBgColor == config.theme.background;

    return Positioned.fill(
      child: Stack(children: [
        Positioned.fill(
          child: useGlow
              ? MihrabGlow(base: pageBgColor, glow: config.theme.glow)
              : ColoredBox(color: pageBgColor),
        ),
        Opacity(
          opacity: config.theme.isLight ? 0.12 : 0.05,
          child: SizedBox.expand(
            child: Image.asset(
              'assets/images/islamic_pattern.png',
              repeat: ImageRepeat.repeat,
              fit: BoxFit.none,
              color: config.theme.isLight ? Iluminasi.goldDeep : null,
              colorBlendMode: config.theme.isLight ? BlendMode.srcIn : null,
            ),
          ),
        ),
      ]),
    );
  }
}
