class AppConstants {
  // Nama aplikasi
  static const String appName = 'PERSIS';
  static const String appNameSuffix = 'TIMES';
  static const String appTagline = 'Dewan Hisab dan Rukyat\nPP Persatuan Islam';

  // Default lokasi (Bali - sesuai desain)
  static const double defaultLatitude = -8.650;
  static const double defaultLongitude = 115.217;
  static const double defaultElevation = 100.0;
  static const int defaultTimezone = 8; // WIB

  // Nama-nama waktu salat
  static const List<String> prayerNames = [
    'Subuh',
    'Akhir Subuh',
    'Duha',
    'Zuhur',
    'Asar',
    'Magrib',
    'Isya',
    'Akhir Isya',
  ];

  // Nama hari dalam Bahasa Indonesia
  static const List<String> hariIndonesia = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Ahad',
  ];

  // Nama bulan Masehi
  static const List<String> bulanMasehi = [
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

  // Nama bulan Hijriyah
  static const List<String> bulanHijriyah = [
    'al-Muharram',
    'Shafar',
    'Rabiul Awal',
    'Rabiul Akhir',
    'Jumadal Awal',
    'Jumadal Akhir',
    'Rajab',
    'Syaban',
    'Ramadhan',
    'Syawal',
    'Zulqaidah',
    'Zulhijjah'
  ];
}
