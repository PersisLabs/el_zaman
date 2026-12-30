import 'package:el_zaman/pages/display/models/display_config.dart';
import 'package:el_zaman/pages/display/models/strip_info.dart';
import 'package:el_zaman/pages/display/panels/rotating_panel.dart';
import 'package:flutter_test/flutter_test.dart';

final _jadwal = [
  {'nama': 'Subuh', 'jam': '04:12'},
  {'nama': 'Syuruk', 'jam': '05:34'},
  {'nama': 'Zuhur', 'jam': '11:53'},
  {'nama': 'Magrib', 'jam': '18:09'},
];

PanelStaticData _harian({double? bayang2 = 16.9}) => PanelStaticData(
      rashdulQiblat: DateTime(2027, 5, 28, 16, 17, 56),
      antipodaKabah: DateTime(2027, 1, 14, 4, 29),
      awalRamadhan: DateTime(2027, 2, 8),
      idulFitri: DateTime(2027, 3, 10),
      idulAdha: DateTime(2027, 5, 17),
      daftarGerhana: [
        GerhanaRingkas(
            label: 'Gerhana Matahari Sebagian',
            bulan: false,
            waktu: DateTime(2027, 2, 6, 23, 9),
            terlihat: false),
        GerhanaRingkas(
            label: 'Gerhana Bulan Total',
            bulan: true,
            waktu: DateTime(2028, 12, 31, 23, 52),
            terlihat: true),
      ],
      isAyyamulBidh: false,
      isTasuaAsyura: false,
      isHariTasyrik: false,
      isRamadhan: false,
      infoIslamLabel: '',
      bulanHijri: 7,
      tanggalHijri: 21,
      tahunHijri: 1448,
      bayang1: 8.744,
      bayang2: bayang2,
      kiblatAz: 295.1688,
    );

void main() {
  final now = DateTime(2026, 12, 30, 10, 0);

  test('format: DMS, jam desimal, asensiorekta, sisa waktu, zona', () {
    expect(derajatDms(295.1688), '295° 10′ 08″');
    expect(jamDesimal(8.744), '08:45');
    expect(jamDesimal(null), isNull);
    expect(asensiorekta(279.2455), '18j 37m');
    expect(derajatDesimal(-23.166), '−23,2°');
    expect(
        sisaPanjang(
            const Duration(days: 149, hours: 5, minutes: 29, seconds: 11)),
        '149 hari 05 jam 29 mnt 11 dtk lagi');
    expect(sisaPanjang(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '01 jam 02 mnt 03 dtk lagi');
    expect(labelZona(7), 'WIB');
    expect(labelZona(9), 'WIT');
    expect(labelZona(5.5), 'UTC+5.5');
  });

  test('urutan strip mengikuti issue #68', () {
    final items = susunStripInfo(
      config: const DisplayConfig(namaMasjid: 'Al-Ikhlas'),
      now: now,
      tz: 7,
      waktuSalat: _jadwal,
      harian: _harian(),
    );
    expect(items.map((e) => e.judul), [
      'Bayangan Kiblat hari ini',
      'Arah Kiblat Al-Ikhlas',
      'Rashdul Qiblat',
      "Antipoda Ka'bah",
      'Awal Ramadhan 1448 H',
      'Idul Fitri 1448 H',
      'Idul Adha 1448 H',
      'Gerhana Matahari Sebagian', // yang terlihat → kotak kanan
    ]);
    expect(items[0].isi.map((e) => e.$2), ['08:45 WIB', '16:54 WIB']);
    expect(items[2].isi.single.$2, 'Jumat, 28 Mei 2027, 16:17 WIB');
    expect(items[2].target, DateTime(2027, 5, 28, 16, 17, 56));
  });

  test('bayangan di luar Syuruk–Magrib tidak ditampilkan', () {
    final items = susunStripInfo(
      config: const DisplayConfig(),
      now: now,
      tz: 7,
      waktuSalat: _jadwal,
      harian: _harian(bayang2: 4.9), // 04:54, Matahari belum terbit
    );
    expect(items.first.isi.map((e) => e.$2), ['08:45 WIB']);
  });

  test('tahun Hijriah hari besar melompat setelah lewat', () {
    final h = _harian();
    final syawal = PanelStaticData(
      awalRamadhan: DateTime(2028, 1, 28),
      idulFitri: DateTime(2027, 3, 10),
      idulAdha: DateTime(2027, 5, 17),
      isAyyamulBidh: false,
      isTasuaAsyura: false,
      isHariTasyrik: false,
      isRamadhan: false,
      infoIslamLabel: '',
      bulanHijri: 9,
      tanggalHijri: 20,
      tahunHijri: h.tahunHijri,
    );
    final judul = susunStripInfo(
      config: const DisplayConfig(),
      now: now,
      tz: 7,
      waktuSalat: _jadwal,
      harian: syawal,
    ).map((e) => e.judul);
    expect(judul, containsAll(['Awal Ramadhan 1449 H', 'Idul Fitri 1448 H']));
  });

  test('PanelStaticData menyimpan antipoda & gerhana ke cache', () {
    final r = PanelStaticData.fromJsonString(_harian().toJsonString());
    expect(r.antipodaKabah, DateTime(2027, 1, 14, 4, 29));
    expect(r.daftarGerhana.map((g) => (g.label, g.terlihat)), [
      ('Gerhana Matahari Sebagian', false),
      ('Gerhana Bulan Total', true),
    ]);
  });
}
