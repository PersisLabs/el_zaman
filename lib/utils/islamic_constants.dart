import 'package:flutter/material.dart';

class IslamicConstants {
  // Prayer names in order
  static const List<String> prayerNames = [
    'Subuh',
    'Syuruk',
    'Duha',
    'Zuhur',
    'Asar',
    'Magrib',
    'Isya',
    'Akhir Isya',
  ];

  // Prayers that trigger adzan notification
  static const Set<String> adzanPrayers = {
    'Subuh',
    'Zuhur',
    'Asar',
    'Magrib',
    'Isya',
  };

  // Prayer ID mapping for notifications
  static const Map<String, int> prayerIds = {
    'Subuh': 1,
    'Syuruk': 2,
    'Duha': 3,
    'Zuhur': 4,
    'Asar': 5,
    'Magrib': 6,
    'Isya': 7,
    'Akhir Isya': 8,
  };

  // Calendar system keys
  static const List<String> kalenderOptions = [
    'IR MABIMS (Kemenag RI, PERSIS, NU)',
    'IR Turki/KHGT (Muhamadiyah)',
  ];

  // Qibla calculation methods
  static const List<String> kiblatOptions = [
    'Spherical Trigonometri',
    'Ellipsoid',
    'Vincenty',
  ];

  // Versi perhitungan waktu salat
  static const List<String> versiOptions = [
    'Persatuan Islam',
    'Kemenag RI',
    'Nahdlatul Ulama',
    'Muhamadiyah',
    'Egyptian General Autority of Survey',
    'Islamic Society of North America',
    'Muslim World League',
    'University of Islamic Sience, Karachi',
    'Custom',
  ];

  // Default ihtiyath values (in minutes)
  static const Map<String, int> defaultIhtiyath = {
    'Subuh': 0,
    'Syuruq': 0,
    'Zuhur': 0,
    'Asar': 0,
    'Magrib': 0,
    'Isya': 0,
  };

  // UI Constants
  static const double headerHeight = 280.0;
  static const double prayerBarItemWidth = 90.0;
  static const double locationChangeThresholdMeters = 50.0;
  static const double elevationChangeThreshold = 10.0;

  // Timer intervals
  static const Duration clockInterval = Duration(seconds: 1);
  static const Duration dateToggleInterval = Duration(seconds: 3);
  static const Duration debounceMs = Duration(milliseconds: 100);
  static const Duration scrollAnimDuration = Duration(milliseconds: 500);

  // Colors
  static const Color primaryGreen = Color(0xFF2d6a3f);
  static const Color darkText = Color(0xFF1A1A1A);
  static const Color bodyBg = Color(0xFFF7F5F0);

  // Nama hari dan bulan
  static const List<String> namaHari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Ahad',
  ];

  static const List<String> namaBulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
}
