// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/services/persis_berita_service.dart
//
// Berita terbaru dari API CMS persis.or.id (Laravel Sanctum, Bearer
// token dari .env: PERSIS_API_TOKEN). Daftar berita & fotonya disimpan
// di disk supaya layar tetap menampilkan berita saat internet putus, dan
// disegarkan paling sering tiap [_umurCache].
//
// Catatan API: `GET /api/berita` diurutkan `updated_at` yang ikut berubah
// setiap kali berita dibaca, jadi berita LAMA yang baru dibuka bisa ada
// di urutan atas. Karena itu diambil berita yang TERBIT beberapa hari
// terakhir (`tanggal_awal` = batas published_at), lalu diurutkan sendiri
// berdasarkan `published_at`.
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class BeritaPersis {
  final String id;
  final String judul;
  final String kategori;
  final String ringkasan;
  final DateTime? terbit;
  final String url;
  final String? gambarUrl;

  /// Foto yang sudah diunduh ke disk (null bila belum/gagal).
  final String? gambarPath;

  const BeritaPersis({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.ringkasan,
    required this.terbit,
    required this.url,
    this.gambarUrl,
    this.gambarPath,
  });

  BeritaPersis denganGambar(String? path) => BeritaPersis(
        id: id,
        judul: judul,
        kategori: kategori,
        ringkasan: ringkasan,
        terbit: terbit,
        url: url,
        gambarUrl: gambarUrl,
        gambarPath: path,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'judul': judul,
        'kategori': kategori,
        'ringkasan': ringkasan,
        'terbit': terbit?.toIso8601String(),
        'url': url,
        'gambarUrl': gambarUrl,
        'gambarPath': gambarPath,
      };

  factory BeritaPersis.fromJson(Map<String, dynamic> j) => BeritaPersis(
        id: j['id'] as String,
        judul: j['judul'] as String? ?? '',
        kategori: j['kategori'] as String? ?? '',
        ringkasan: j['ringkasan'] as String? ?? '',
        terbit: DateTime.tryParse(j['terbit'] as String? ?? ''),
        url: j['url'] as String? ?? 'https://persis.or.id',
        gambarUrl: j['gambarUrl'] as String?,
        gambarPath: j['gambarPath'] as String?,
      );

  /// Satu item dari respons `GET /api/berita`. Null bila tidak layak
  /// tampil (tanpa id/judul).
  static BeritaPersis? dariApi(Map<String, dynamic> j) {
    final id = j['id'] as String?;
    final judul = teksPolos(j['title'] as String? ?? '');
    if (id == null || judul.isEmpty) return null;
    final slug = (j['slug'] as String? ?? '').trim();
    final kat = j['content_category'];
    return BeritaPersis(
      id: id,
      judul: judul,
      kategori: kat is Map ? teksPolos(kat['name'] as String? ?? '') : '',
      ringkasan: teksPolos(j['desc_seo'] as String? ?? ''),
      // published_at dari server memakai waktu lokal (WIB), tanpa zona.
      terbit: DateTime.tryParse(
          (j['published_at'] as String? ?? '').replaceFirst(' ', 'T')),
      url: slug.isEmpty
          ? 'https://persis.or.id'
          : 'https://persis.or.id/news/read/$slug',
      gambarUrl: (j['featured_image'] as String?)?.trim().isNotEmpty == true
          ? (j['featured_image'] as String).trim()
          : null,
    );
  }
}

/// Buang tag HTML & ubah entitas umum (judul CMS berupa HTML, mis.
/// `<p><strong>Judul</strong></p>` atau `&amp;`).
@visibleForTesting
String teksPolos(String html) {
  var s = html.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'<[^>]*>'), '');
  const entitas = {
    '&amp;': '&',
    '&quot;': '"',
    '&#39;': "'",
    '&#039;': "'",
    '&apos;': "'",
    '&lt;': '<',
    '&gt;': '>',
    '&nbsp;': ' ',
    '&ndash;': '–',
    '&mdash;': '—',
    '&rsquo;': '’',
    '&lsquo;': '‘',
    '&rdquo;': '”',
    '&ldquo;': '“',
    '&hellip;': '…',
  };
  entitas.forEach((k, v) => s = s.replaceAll(k, v));
  s = s.replaceAllMapped(RegExp(r'&#(\d+);'),
      (m) => String.fromCharCode(int.tryParse(m[1]!) ?? 32));
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Urutkan berdasarkan tanggal terbit (terbaru dulu) & ambil [jumlah].
@visibleForTesting
List<BeritaPersis> pilihTerbaru(List<dynamic> data, {int jumlah = 6}) {
  final hasil = <BeritaPersis>[];
  final sudah = <String>{};
  for (final e in data) {
    if (e is! Map<String, dynamic>) continue;
    final b = BeritaPersis.dariApi(e);
    if (b == null || !sudah.add(b.id)) continue;
    hasil.add(b);
  }
  hasil.sort(
      (a, b) => (b.terbit ?? DateTime(0)).compareTo(a.terbit ?? DateTime(0)));
  return hasil.take(jumlah).toList();
}

class PersisBeritaService {
  PersisBeritaService._();
  static final PersisBeritaService instance = PersisBeritaService._();

  static const _base = 'https://persis.or.id/api/berita';
  static const _umurCache = Duration(hours: 1);
  static const _jumlah = 6;

  List<BeritaPersis>? _cache;
  DateTime? _diambil;
  Future<List<BeritaPersis>>? _berjalan;

  String get _token {
    if (!dotenv.isInitialized) return '';
    return (dotenv.env['PERSIS_API_TOKEN'] ?? '').trim();
  }

  /// Token tersedia → berita diambil dari API (bukan screenshot halaman).
  bool get aktif => _token.isNotEmpty;

  /// Berita terbaru. Memakai cache (memori/disk) bila masih segar; bila
  /// API gagal, kembali ke cache disk apa pun umurnya. Daftar kosong
  /// berarti tidak ada berita (pemanggil boleh memakai cara cadangan).
  Future<List<BeritaPersis>> ambil({bool paksa = false}) {
    if (!aktif) return Future.value(const []);
    if (!paksa &&
        _cache != null &&
        _diambil != null &&
        DateTime.now().difference(_diambil!) < _umurCache) {
      return Future.value(_cache);
    }
    return _berjalan ??= _ambil(paksa).whenComplete(() => _berjalan = null);
  }

  Future<Directory> _folder() async {
    final d = Directory('${(await getApplicationSupportDirectory()).path}'
        '/berita_persis');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<List<BeritaPersis>> _ambil(bool paksa) async {
    final folder = await _folder();
    final berkasCache = File('${folder.path}/berita.json');

    // Cache disk masih segar (mis. aplikasi baru dibuka ulang).
    if (!paksa && _cache == null) {
      final c = await _bacaCache(berkasCache);
      if (c != null &&
          DateTime.now().difference(c.$1) < _umurCache &&
          c.$2.isNotEmpty) {
        _cache = c.$2;
        _diambil = c.$1;
        return c.$2;
      }
    }

    try {
      final awal = DateTime.now().subtract(const Duration(days: 10));
      final tgl = '${awal.year}-${awal.month.toString().padLeft(2, '0')}-'
          '${awal.day.toString().padLeft(2, '0')}';
      final uri = Uri.parse('$_base?pagination=30&page=1&tanggal_awal=$tgl');
      final res = await http.get(uri, headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $_token',
      }).timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) {
        throw HttpException('HTTP ${res.statusCode}');
      }
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      final data = body is Map<String, dynamic> ? body['data'] : null;
      if (data is! List) throw const FormatException('tanpa "data"');
      var daftar = pilihTerbaru(data, jumlah: _jumlah);
      if (daftar.isEmpty) throw const FormatException('berita kosong');

      daftar = await _unduhGambar(folder, daftar);
      _hapusGambarLama(folder, daftar);
      final sekarang = DateTime.now();
      await berkasCache.writeAsString(jsonEncode({
        'diambil': sekarang.toIso8601String(),
        'berita': daftar.map((e) => e.toJson()).toList(),
      }));
      _cache = daftar;
      _diambil = sekarang;
      debugPrint('📰 [BERITA] ${daftar.length} berita dari API persis.or.id');
      return daftar;
    } catch (e) {
      debugPrint('⚠️ [BERITA] API gagal: $e — pakai cache');
      final c = _cache != null ? null : await _bacaCache(berkasCache);
      if (c != null) {
        _cache = c.$2;
      }
      // Coba lagi lebih cepat (15 menit) daripada umur cache penuh.
      _diambil =
          DateTime.now().subtract(_umurCache - const Duration(minutes: 15));
      return _cache ?? const [];
    }
  }

  Future<(DateTime, List<BeritaPersis>)?> _bacaCache(File f) async {
    try {
      if (!await f.exists()) return null;
      final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      final t = DateTime.tryParse(j['diambil'] as String? ?? '');
      final daftar = [
        for (final e in (j['berita'] as List? ?? const []))
          if (e is Map<String, dynamic>) BeritaPersis.fromJson(e),
      ];
      return t == null ? null : (t, daftar);
    } catch (_) {
      return null;
    }
  }

  Future<List<BeritaPersis>> _unduhGambar(
      Directory folder, List<BeritaPersis> daftar) async {
    return Future.wait(daftar.map((b) async {
      final url = b.gambarUrl;
      if (url == null) return b;
      final f = File('${folder.path}/${b.id}.img');
      if (await f.exists() && await f.length() > 0)
        return b.denganGambar(f.path);
      try {
        final res =
            await http.get(Uri.parse(url)).timeout(const Duration(seconds: 25));
        final tipe = res.headers['content-type'] ?? '';
        if (res.statusCode == 200 &&
            tipe.startsWith('image/') &&
            res.bodyBytes.length < 8 * 1024 * 1024) {
          await f.writeAsBytes(res.bodyBytes, flush: true);
          return b.denganGambar(f.path);
        }
      } catch (e) {
        debugPrint('⚠️ [BERITA] gagal unduh foto ${b.id}: $e');
      }
      return b;
    }));
  }

  /// Hapus foto berita yang sudah tidak ditampilkan (hemat penyimpanan
  /// perangkat yang menyala bertahun-tahun).
  void _hapusGambarLama(Directory folder, List<BeritaPersis> daftar) {
    final dipakai = daftar.map((e) => '${e.id}.img').toSet();
    try {
      for (final f in folder.listSync()) {
        final nama = f.uri.pathSegments.last;
        if (nama.endsWith('.img') && !dipakai.contains(nama)) f.deleteSync();
      }
    } catch (_) {}
  }
}
