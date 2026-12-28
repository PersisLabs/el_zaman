import 'package:flutter/material.dart';

class AppTheme {
  // Warna utama sesuai desain PERSIS Times
  static const Color darkGreen = Color(0xFF0D3B1F);
  static const Color mediumGreen = Color(0xFF1A5C30);
  static const Color lightGreen = Color(0xFF2E7D46);

  // ✅ TAMBAHAN WARNA BARU (Hijau Lembut)
  static const Color softGreen = Color(0xFF81C784); // Hijau pastel medium
  static const Color pastelGreen = Color(0xFFA5D6A7); // Hijau pastel terang
  static const Color mintGreen = Color(0xFFC8E6C9); // Hijau mint sangat terang
  static const Color sageGreen = Color(0xFF9CAF88);

  // ... warna lainnya ...
  static const Color gold = Color(0xFFD4A843);
  static const Color goldLight = Color(0xFFF0C96A);
  static const Color white = Color(0xFFFFFFFF);
  static const Color lightGrey = Color(0xFFF5F5F5);
  static const Color cardBg = Color(0xFFFFFFFF);

  static ThemeData get theme {
    return ThemeData(
      // Highlight fokus remote Android TV (D-pad) yang jelas terlihat.
      focusColor: gold.withValues(alpha: 0.35),
      useMaterial3: true,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: darkGreen,
      colorScheme: const ColorScheme.dark(
        primary: mediumGreen,
        secondary: gold,
        surface: Color(0xFF1A2E20),
        onPrimary: white,
        onSecondary: darkGreen,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: mediumGreen,
        foregroundColor: white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: white,
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Poppins',
          color: white,
          fontSize: 48,
          fontWeight: FontWeight.bold,
        ),
        displayMedium: TextStyle(
          fontFamily: 'Poppins',
          color: white,
          fontSize: 36,
          fontWeight: FontWeight.bold,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'Poppins',
          color: white,
          fontSize: 28,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Poppins',
          color: white,
          fontSize: 22,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Poppins',
          color: white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(fontFamily: 'Poppins', color: white, fontSize: 16),
        bodyMedium: TextStyle(
          fontFamily: 'Poppins',
          color: white,
          fontSize: 14,
        ),
        labelSmall: TextStyle(
          fontFamily: 'Poppins',
          color: gold,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: mediumGreen,
          foregroundColor: white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
    );
  }

  // Style khusus untuk teks nama waktu salat (ZUHUR, ASHAR, dll)
  static const TextStyle prayerNameStyle = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 40,
    fontWeight: FontWeight.bold,
    color: darkGreen,
    letterSpacing: 2,
  );

  // Style untuk waktu salat (12:04) — Inter untuk angka
  static const TextStyle prayerTimeStyle = TextStyle(
    fontFamily: 'Inter',
    fontSize: 52,
    fontWeight: FontWeight.bold,
    color: darkGreen,
  );

  // Style untuk label WIB
  static const TextStyle timezoneStyle = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 20,
    fontWeight: FontWeight.w500,
    color: darkGreen,
  );

  // Style untuk gold/emas (nama aplikasi "TIMES")
  static const TextStyle goldTextStyle = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: gold,
  );

  // Style untuk angka koordinat, stepper, dan nilai numerik — Inter
  static const TextStyle numberStyle = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Color(0xFF555555),
  );

  // Style untuk angka bold (stepper value, jam, dll) — Inter
  static const TextStyle numberBoldStyle = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: Color(0xFF1A1A1A),
  );

  // Gradient hijau gelap untuk background
  static const LinearGradient darkGreenGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [darkGreen, Color(0xFF0A2E17)],
  );
}
