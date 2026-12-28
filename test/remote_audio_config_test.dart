import 'package:el_zaman/pages/display/models/display_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Audio azan kustom', () {
    test('tanpa berkas kustom → suara bawaan (null)', () {
      expect(const DisplayConfig().audioAzanUntuk('Zuhur'), isNull);
    });

    test('Subuh memakai berkas khusus bila ada, waktu lain memakai umum', () {
      final c = const DisplayConfig().copyWith(
        azanAudioPath: '/a/umum.mp3',
        azanSubuhAudioPath: '/a/subuh.mp3',
      );
      expect(c.audioAzanUntuk('Subuh'), '/a/subuh.mp3');
      expect(c.audioAzanUntuk('Magrib'), '/a/umum.mp3');
    });

    test('Subuh kembali ke berkas umum bila tidak punya berkas khusus', () {
      final c = const DisplayConfig().copyWith(azanAudioPath: '/a/umum.mp3');
      expect(c.audioAzanUntuk('Subuh'), '/a/umum.mp3');
    });

    test('hapus berkas kembali ke bawaan & tersimpan bolak-balik', () {
      final c = const DisplayConfig()
          .copyWith(azanAudioPath: '/a/umum.mp3', azanSubuhAudioPath: '/s.mp3');
      final r = DisplayConfig.fromJsonString(c.toJsonString());
      expect(r.azanSubuhAudioPath, '/s.mp3');
      final h = r.copyWith(hapusAzanAudio: true, hapusAzanSubuhAudio: true);
      expect(h.azanAudioPath, isNull);
      expect(h.azanSubuhAudioPath, isNull);
    });
  });
}
