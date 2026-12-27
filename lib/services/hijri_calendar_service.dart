import 'package:persis_times/persis_times.dart';
import 'package:flutter/foundation.dart';

class HijriDate {
  final int day;
  final int month;
  final int year;
  final String monthName;
  final String weekday;
  final String formatted;

  const HijriDate({
    required this.day,
    required this.month,
    required this.year,
    required this.monthName,
    required this.weekday,
    required this.formatted,
  });

  factory HijriDate.parse({
    required String raw,
    required String weekday,
  }) {
    // Parse format: "15 Ramadan 1446 H" atau "15-09-1446"
    final parts = raw.trim().split(RegExp(r'\s+|-'));

    if (parts.length >= 3) {
      final day = int.tryParse(parts[0]) ?? 1;
      final monthName = parts[1];
      final year = int.tryParse(parts[2]) ?? 1446;

      return HijriDate(
        day: day,
        month: _getMonthNumber(monthName),
        year: year,
        monthName: monthName,
        weekday: weekday,
        formatted: raw,
      );
    }

    // Fallback
    return HijriDate(
      day: 1,
      month: 1,
      year: 1446,
      monthName: 'Muharram',
      weekday: weekday,
      formatted: raw,
    );
  }

  static int _getMonthNumber(String monthName) {
    final months = [
      'Muharram',
      'Safar',
      'Rabiul Awal',
      'Rabiul Akhir',
      'Jumadil Awal',
      'Jumadil Akhir',
      'Rajab',
      'Sya\'ban',
      'Ramadan',
      'Syawwal',
      'Dzulqa\'dah',
      'Dzulhijjah'
    ];

    final index = months
        .indexWhere((m) => m.toLowerCase().contains(monthName.toLowerCase()));

    return index >= 0 ? index + 1 : 1;
  }

  String get fullFormatted => '$weekday, $formatted';

  @override
  String toString() => formatted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HijriDate &&
          runtimeType == other.runtimeType &&
          day == other.day &&
          month == other.month &&
          year == other.year;

  @override
  int get hashCode => day.hashCode ^ month.hashCode ^ year.hashCode;
}

class HijriCalendarService {
  final CalendarService calendarService;

  HijriCalendarService({
    CalendarService? calendarService,
  }) : calendarService = calendarService ?? CalendarService();

  /// Konversi tanggal Masehi ke Hijriah
  HijriDate convert({
    required DateTime gregorian,
    required String calendarSystem,
  }) {
    try {
      String raw;

      switch (calendarSystem.toLowerCase()) {
        case 'turki':
          raw = calendarService.serviceKalenderHijriahTURKI(
            gregorian.day,
            gregorian.month,
            gregorian.year,
          );
          break;
        case 'wujudul':
          raw = calendarService.serviceKalenderHijriahWH(
            gregorian.day,
            gregorian.month,
            gregorian.year,
          );
          break;
        case 'ummulqura':
          raw = calendarService.serviceKalenderHijriahUQ(
            gregorian.day,
            gregorian.month,
            gregorian.year,
          );
          break;
        case 'mabims':
        default:
          raw = calendarService.serviceKalenderHijriahMABIMS(
            gregorian.day,
            gregorian.month,
            gregorian.year,
          );
          break;
      }

      return _parseHijriDate(raw, gregorian);
    } catch (e, stackTrace) {
      debugPrint('❌ Error converting to Hijri date: $e\n$stackTrace');
      return _getFallbackDate(gregorian);
    }
  }

  HijriDate _parseHijriDate(String raw, DateTime gregorian) {
    final parts = raw.split('|');
    final hijriPart = parts.length > 1 ? parts[1].trim() : raw;

    return HijriDate.parse(
      raw: hijriPart,
      weekday: _getWeekdayName(gregorian.weekday),
    );
  }

  String _getWeekdayName(int weekday) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Ahad',
    ];

    if (weekday < 1 || weekday > 7) return '';
    return days[weekday - 1];
  }

  HijriDate _getFallbackDate(DateTime gregorian) {
    return HijriDate(
      day: 1,
      month: 1,
      year: 1446,
      monthName: 'Muharram',
      weekday: _getWeekdayName(gregorian.weekday),
      formatted: '1 Muharram 1446 H',
    );
  }

  /// Dapatkan nama bulan Hijriah
  static String getMonthName(int month) {
    const months = [
      'Muharram',
      'Safar',
      'Rabiul Awal',
      'Rabiul Akhir',
      'Jumadil Awal',
      'Jumadil Akhir',
      'Rajab',
      'Sya\'ban',
      'Ramadan',
      'Syawwal',
      'Dzulqa\'dah',
      'Dzulhijjah',
    ];

    if (month < 1 || month > 12) return months[0];
    return months[month - 1];
  }
}
