import 'package:el_zaman/pages/display/models/display_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 1 Jan 2027 = Jumat.
  final j1 = PetugasJumat(
      id: 'a', tanggal: DateTime(2027, 1, 1), khatib: 'Ust. A', imam: 'Ust. B');
  final j2 = PetugasJumat(
      id: 'b', tanggal: DateTime(2027, 1, 8), khatib: 'Ust. C', imam: 'Ust. D');
  final kosong = PetugasJumat(id: 'c', tanggal: DateTime(2027, 1, 15));

  group('jumatTerdekat', () {
    test('tampil sepekan sebelumnya, pilih yang paling dekat', () {
      expect(jumatTerdekat([j2, j1], DateTime(2026, 12, 26)), j1); // Sabtu
      expect(jumatTerdekat([j2, j1], DateTime(2026, 12, 25)), isNull); // 7 hari
    });
    test('hari Jumat itu sendiri masih tampil, besoknya pindah', () {
      expect(jumatTerdekat([j1, j2], DateTime(2027, 1, 1, 14)), j1);
      expect(jumatTerdekat([j1, j2], DateTime(2027, 1, 2)), j2);
    });
    test('jadwal tanpa nama diabaikan', () {
      expect(jumatTerdekat([kosong], DateTime(2027, 1, 10)), isNull);
    });
  });

  group('imamUntuk', () {
    const rawatib = {'Subuh': 'Ust. S', 'Zuhur': 'Ust. Z'};
    test('salat biasa memakai imam rawatib', () {
      expect(
          imamUntuk(
              nama: 'Subuh',
              now: DateTime(2027, 1, 1, 4),
              jadwalJumat: [j1],
              imamRawatib: rawatib),
          'Ust. S');
    });
    test('Zuhur hari Jumat memakai imam Jumat, hari lain rawatib', () {
      expect(
          imamUntuk(
              nama: 'Zuhur',
              now: DateTime(2027, 1, 1, 12),
              jadwalJumat: [j1],
              imamRawatib: rawatib),
          'Ust. B');
      expect(
          imamUntuk(
              nama: 'Zuhur',
              now: DateTime(2027, 1, 2, 12),
              jadwalJumat: [j1],
              imamRawatib: rawatib),
          'Ust. Z');
    });
    test('belum diisi → null', () {
      expect(
          imamUntuk(
              nama: 'Asar',
              now: DateTime(2027, 1, 2),
              jadwalJumat: const [],
              imamRawatib: rawatib),
          isNull);
    });
  });

  group('Simpan & muat', () {
    test('jadwal & imam tersimpan bolak-balik, terurut tanggal', () {
      final c = const DisplayConfig().copyWith(
        jadwalJumat: [j2, j1],
        imamRawatib: {'Magrib': 'Ust. M'},
      );
      final r = DisplayConfig.fromJsonString(c.toJsonString());
      expect(r.jadwalJumat.map((e) => e.id), ['a', 'b']);
      expect(r.jadwalJumat.first.khatib, 'Ust. A');
      expect(r.jadwalJumat.first.tanggalIso, '2027-01-01');
      expect(r.imamRawatib, {'Magrib': 'Ust. M'});
      expect(r.petugasAktif, isTrue);
    });
    test(
        'data dari panel HP: tanggal rusak dibuang, imam kosong & '
        'waktu asing diabaikan', () {
      final r = DisplayConfig.fromJson({
        'jadwalJumat': [
          {'id': 'x', 'tanggal': 'bukan-tanggal', 'khatib': 'A'},
          {'id': 'y', 'tanggal': '2027-01-08', 'khatib': ' Ust. C '},
        ],
        'imamRawatib': {'Subuh': '  ', 'Duha': 'X', 'Isya': 'Ust. I'},
      });
      expect(r.jadwalJumat.single.khatib, 'Ust. C');
      expect(r.imamRawatib, {'Isya': 'Ust. I'});
    });
    test('format tanggal Indonesia', () {
      expect(
          formatTanggalPanjang(DateTime(2027, 1, 1)), 'Jumat, 1 Januari 2027');
    });
  });
}
