import 'package:el_zaman/pages/display/models/display_config.dart';
import 'package:el_zaman/pages/display/services/azan_audio_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final jadwal = [
    {'nama': 'Subuh', 'jam': '04:30'},
    {'nama': 'Syuruk', 'jam': '05:45'},
    {'nama': 'Zuhur', 'jam': '11:50'},
    {'nama': 'Akhir Isya', 'jam': '23:10'},
  ];
  DateTime t(int h, int m, [int s = 0]) => DateTime(2026, 12, 29, h, m, s);

  group('azanJatuhTempo', () {
    test('tepat di menit azan', () {
      expect(azanJatuhTempo(waktuSalat: jadwal, now: t(4, 30)), 'Subuh');
    });
    test('masih dalam jendela mulai', () {
      expect(azanJatuhTempo(waktuSalat: jadwal, now: t(11, 51, 59)), 'Zuhur');
    });
    test('sebelum waktu & setelah jendela → null', () {
      expect(azanJatuhTempo(waktuSalat: jadwal, now: t(4, 29, 59)), isNull);
      expect(azanJatuhTempo(waktuSalat: jadwal, now: t(4, 32)), isNull);
    });
    test('waktu non-wajib tidak diazankan', () {
      expect(azanJatuhTempo(waktuSalat: jadwal, now: t(5, 45)), isNull);
      expect(azanJatuhTempo(waktuSalat: jadwal, now: t(23, 10)), isNull);
    });
  });

  group('DisplayConfig suara azan', () {
    test('default aktif untuk semua waktu', () {
      const c = DisplayConfig();
      expect(c.azanBersuaraUntuk('Subuh'), isTrue);
      expect(c.azanVolume, 100);
    });
    test('JSON lama tanpa field baru tetap terbaca', () {
      final c = DisplayConfig.fromJson({'namaMasjid': 'Al-Ikhlas'});
      expect(c.azanSuaraAktif, isTrue);
      expect(c.azanSuaraWaktu.length, 5);
      expect(c.iqamahBeepAktif, isTrue);
    });
    test('pilihan per waktu & volume tersimpan bolak-balik', () {
      final c = const DisplayConfig().copyWith(
        azanVolume: 60,
        azanSuaraWaktu: {
          ...DisplayConfig.defaultAzanSuaraWaktu,
          'Subuh': false
        },
      );
      final r = DisplayConfig.fromJsonString(c.toJsonString());
      expect(r.azanVolume, 60);
      expect(r.azanBersuaraUntuk('Subuh'), isFalse);
      expect(r.azanBersuaraUntuk('Isya'), isTrue);
      expect(
          r.copyWith(azanSuaraAktif: false).azanBersuaraUntuk('Isya'), isFalse);
    });
    test('volume di luar rentang dipotong', () {
      expect(DisplayConfig.fromJson({'azanVolume': 250}).azanVolume, 100);
    });
  });
}
