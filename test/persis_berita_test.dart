import 'package:el_zaman/pages/display/services/persis_berita_service.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> item(String id, String terbit,
        {String title = '<p><strong>Judul</strong></p>'}) =>
    {
      'id': id,
      'title': title,
      'slug': 'judul-$id',
      'desc_seo': 'Ringkasan &amp; isi',
      'featured_image': 'https://contoh.id/$id.jpg',
      'published_at': terbit,
      'content_category': {'name': 'News'},
    };

void main() {
  test('judul HTML & entitas jadi teks polos', () {
    expect(teksPolos('<p><strong>Kulit &amp; Anggota</strong></p>'),
        'Kulit & Anggota');
    expect(teksPolos('A<br/>B&nbsp;&#8220;C&#8221;'), 'A B “C”');
  });

  test('urut berdasarkan tanggal terbit, bukan urutan API', () {
    final hasil = pilihTerbaru([
      item('lama', '2025-03-13 15:18:39'), // baru dibaca → urutan atas API
      item('baru', '2026-12-29 07:59:24'),
      item('kemarin', '2026-12-28 18:07:14'),
    ], jumlah: 2);
    expect(hasil.map((e) => e.id), ['baru', 'kemarin']);
    final b = hasil.first;
    expect(b.judul, 'Judul');
    expect(b.ringkasan, 'Ringkasan & isi');
    expect(b.kategori, 'News');
    expect(b.url, 'https://persis.or.id/news/read/judul-baru');
    expect(b.terbit, DateTime(2026, 12, 29, 7, 59, 24));
  });

  test('item tanpa judul / duplikat / rusak dibuang', () {
    final hasil = pilihTerbaru([
      item('a', '2026-12-29 07:00:00', title: '<p></p>'),
      item('b', '2026-12-29 07:00:00'),
      item('b', '2026-12-29 07:00:00'),
      'bukan map',
    ]);
    expect(hasil.map((e) => e.id), ['b']);
  });

  test('cache JSON bolak-balik', () {
    final b = pilihTerbaru([item('x', '2026-12-29 07:00:00')]).first;
    final r = BeritaPersis.fromJson(b.denganGambar('/tmp/x.img').toJson());
    expect(r.gambarPath, '/tmp/x.img');
    expect(r.judul, b.judul);
    expect(r.terbit, b.terbit);
  });

  test('tanpa token → service nonaktif & daftar kosong', () async {
    expect(PersisBeritaService.instance.aktif, isFalse);
    expect(await PersisBeritaService.instance.ambil(), isEmpty);
  });
}
