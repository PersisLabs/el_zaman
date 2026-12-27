/// Konstanta khusus penjadwalan notifikasi waktu salat.
/// Versi ringkas dari HomeConstants (PERSIS TIMES) — hanya bagian
/// yang dibutuhkan untuk scheduling notifikasi, tanpa menu items,
/// warna UI, atau opsi settings yang tidak relevan untuk el-Zaman.
class PrayerNotificationConstants {
  /// Waktu salat yang menggunakan suara adzan saat notifikasi.
  static const Set<String> adzanPrayers = {
    'Subuh',
    'Zuhur',
    'Asar',
    'Magrib',
    'Isya',
  };

  /// ID unik notifikasi untuk masing-masing waktu salat.
  /// Dipakai flutter_local_notifications untuk membedakan/replace notifikasi.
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
}
