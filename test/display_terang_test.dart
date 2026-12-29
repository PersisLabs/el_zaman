import 'package:el_zaman/pages/display/models/display_config.dart';
import 'package:el_zaman/pages/display/zones/salat_bar_zone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final jadwal = [
    {'nama': 'Subuh', 'jam': '04:12'},
    {'nama': 'Syuruk', 'jam': '05:33'},
    {'nama': 'Zuhur', 'jam': '11:53'},
    {'nama': 'Asar', 'jam': '15:20'},
    {'nama': 'Magrib', 'jam': '18:09'},
    {'nama': 'Isya', 'jam': '19:25'},
    {'nama': 'Akhir Isya', 'jam': '00:10'},
  ];

  group('cariSalatBerikutnya', () {
    test('pagi hari → Zuhur dengan sisa waktu yang tepat', () {
      final n = cariSalatBerikutnya(jadwal, DateTime(2026, 12, 29, 7, 22, 30));
      expect(n!.nama, 'Zuhur');
      expect(n.index, 2);
      expect(n.sisa, const Duration(hours: 4, minutes: 30, seconds: 30));
      expect(formatSisaWaktu(n.sisa), '4:30:30');
    });

    test('setelah Isya → Akhir Isya lewat tengah malam', () {
      final n = cariSalatBerikutnya(jadwal, DateTime(2026, 12, 29, 21, 0));
      expect(n!.nama, 'Akhir Isya');
      expect(n.sisa, const Duration(hours: 3, minutes: 10));
    });

    test('lewat tengah malam setelah Akhir Isya → Subuh', () {
      final n = cariSalatBerikutnya(jadwal, DateTime(2026, 12, 30, 1, 0));
      expect(n!.nama, 'Subuh');
      expect(n.index, 0);
    });

    test('Syuruk disembunyikan → sorotan melompat ke Zuhur', () {
      final cfg = const DisplayConfig().copyWith(showSyuruk: false);
      final tampil = salatTampil(jadwal, cfg);
      final n = cariSalatBerikutnya(tampil, DateTime(2026, 12, 29, 4, 0));
      expect(n!.nama, 'Subuh');
      // 05:00: Syuruk (05:33) tidak tampil → langsung Zuhur.
      final n2 = cariSalatBerikutnya(tampil, DateTime(2026, 12, 29, 5, 0));
      expect(n2!.nama, 'Zuhur');
      expect(n2.index, 1);
    });
  });

  group('Tema terang & foto bawaan', () {
    test('bawaan pemasangan baru: tema terang + foto bawaan', () {
      const c = DisplayConfig();
      expect(c.theme, DisplayThemeMode.terang);
      expect(c.theme.isLight, isTrue);
      expect(c.background, DisplayBackground.fotoBawaan);
      expect(c.latarBawaan, LatarBawaan.menara);
    });

    test('pilihan foto bawaan tersimpan bolak-balik', () {
      final c = const DisplayConfig().copyWith(latarBawaan: LatarBawaan.tropis);
      final r = DisplayConfig.fromJsonString(c.toJsonString());
      expect(r.latarBawaan, LatarBawaan.tropis);
      expect(r.latarBawaan.asset, 'assets/images/latar/masjid_tropis.jpg');
    });

    test('data lama tanpa kunci baru tetap memakai pengaturan lama', () {
      final r = DisplayConfig.fromJson({'theme': 1, 'background': 0});
      expect(r.theme, DisplayThemeMode.greenPersis);
      expect(r.background, DisplayBackground.solidTheme);
      expect(LatarBawaan.dariId('tidak-ada'), LatarBawaan.menara);
    });
  });
}
