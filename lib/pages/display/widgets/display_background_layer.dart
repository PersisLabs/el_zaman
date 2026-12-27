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

class DisplayBackgroundLayer extends StatelessWidget {
  final DisplayConfig config;
  final Color pageBgColor;

  const DisplayBackgroundLayer({
    super.key,
    required this.config,
    required this.pageBgColor,
  });

  @override
  Widget build(BuildContext context) {
    if (config.background == DisplayBackground.photoMasjid &&
        config.backgroundImagePath != null) {
      return Positioned.fill(
        child: Stack(children: [
          Image.file(
            File(config.backgroundImagePath!),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, __, ___) => Container(color: pageBgColor),
          ),
        ]),
      );
    }

    return Positioned.fill(
      child: Stack(children: [
        Container(color: pageBgColor),
        Opacity(
          opacity: 0.04,
          child: SizedBox.expand(
            child: Image.asset(
              'assets/images/islamic_pattern.png',
              repeat: ImageRepeat.repeat,
              fit: BoxFit.none,
            ),
          ),
        ),
      ]),
    );
  }
}
