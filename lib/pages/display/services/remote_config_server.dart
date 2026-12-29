// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/services/remote_config_server.dart
// DESKRIPSI: Server HTTP lokal agar pengaturan display bisa diubah dari
// browser HP / laptop di jaringan Wi-Fi yang sama dengan TV.
//
// • Halaman panel: GET /            (assets/web/remote.html)
// • API JSON     : /api/...         (semua butuh header X-Pin kecuali login)
// • Keamanan     : PIN 6 digit, 5x salah → IP dikunci 5 menit. Server hanya
//                  bisa dijangkau dari jaringan lokal (tidak ada port publik).
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../providers/location_provider.dart';
import '../../../utils/device_profile.dart';
import '../../../utils/kota_list.dart';
import '../models/display_config.dart';
import 'azan_audio_service.dart';
import 'display_prefs.dart';

/// Ringkasan status server untuk ditampilkan di layar pengaturan TV.
class RemoteServerStatus {
  final bool aktif;
  final int? port;
  final List<String> alamatIp;
  final String? error;

  const RemoteServerStatus({
    this.aktif = false,
    this.port,
    this.alamatIp = const [],
    this.error,
  });

  /// URL yang dibuka di browser HP, mis. `http://192.168.1.20:8080`.
  List<String> get urls =>
      port == null ? const [] : [for (final ip in alamatIp) 'http://$ip:$port'];
}

class RemoteConfigServer {
  RemoteConfigServer._();
  static final RemoteConfigServer instance = RemoteConfigServer._();

  static const _kEnabled = 'remote_hp_aktif';
  static const _kPin = 'remote_hp_pin';
  static const _portAwal = 8080;
  static const _maxPercobaan = 5;
  static const _lamaKunci = Duration(minutes: 5);
  static const _maxGambar = 15 * 1024 * 1024; // 15 MB
  static const _maxAudio = 20 * 1024 * 1024; // 20 MB
  static const _maxJson = 2 * 1024 * 1024; // 2 MB

  static const _ekstensiGambar = {'jpg', 'jpeg', 'png', 'webp'};
  static const _ekstensiAudio = {'mp3', 'm4a', 'aac', 'ogg', 'wav'};

  HttpServer? _server;
  String _pin = '';
  LocationProvider? _lokasi;
  final Map<String, _Percobaan> _gagal = {};

  /// Naik setiap kali pengaturan diubah dari HP. Halaman display &
  /// pengaturan TV mendengarkan ini untuk memuat ulang konfigurasi.
  final ValueNotifier<int> versiKonfigurasi = ValueNotifier<int>(0);

  final ValueNotifier<RemoteServerStatus> status =
      ValueNotifier<RemoteServerStatus>(const RemoteServerStatus());

  String get pin => _pin;

  /// Dipanggil sekali dari main(); LocationProvider dipakai untuk
  /// membaca & mengubah lokasi masjid dari HP.
  void attachLokasi(LocationProvider lokasi) => _lokasi = lokasi;

  /// Default: aktif di Android TV, nonaktif di HP/tablet.
  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kEnabled) ?? DeviceProfile.isTv;
  }

  Future<void> setEnabled(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, v);
    v ? await start() : await stop();
  }

  /// Mulai server bila diaktifkan. Aman dipanggil berulang.
  Future<void> startIfEnabled() async {
    if (await isEnabled()) await start();
  }

  Future<void> start() async {
    await _muatPin();
    if (_server != null) {
      await refreshAlamat();
      return;
    }
    Object? lastErr;
    for (var port = _portAwal; port < _portAwal + 10; port++) {
      try {
        final s = await HttpServer.bind(InternetAddress.anyIPv4, port);
        _server = s;
        s.listen(_tangani, onError: (e) => debugPrint('⚠️ [REMOTE] $e'));
        debugPrint('🌐 [REMOTE] Server aktif di port $port');
        await refreshAlamat();
        return;
      } catch (e) {
        lastErr = e;
      }
    }
    status.value = RemoteServerStatus(error: 'Gagal membuka port: $lastErr');
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    status.value = const RemoteServerStatus();
  }

  /// Perbarui daftar alamat IP (mis. setelah TV pindah Wi-Fi).
  Future<void> refreshAlamat() async {
    final s = _server;
    if (s == null) return;
    status.value = RemoteServerStatus(
      aktif: true,
      port: s.port,
      alamatIp: await _alamatLokal(),
    );
  }

  Future<String> buatPinBaru() async {
    final prefs = await SharedPreferences.getInstance();
    _pin = _acakPin();
    await prefs.setString(_kPin, _pin);
    _gagal.clear();
    status.value = RemoteServerStatus(
      aktif: status.value.aktif,
      port: status.value.port,
      alamatIp: status.value.alamatIp,
      error: status.value.error,
    ); // memicu tampilan PIN diperbarui
    return _pin;
  }

  Future<void> _muatPin() async {
    if (_pin.isNotEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final tersimpan = prefs.getString(_kPin);
    if (tersimpan != null && RegExp(r'^\d{6}$').hasMatch(tersimpan)) {
      _pin = tersimpan;
    } else {
      await buatPinBaru();
    }
  }

  static String _acakPin() {
    final r = Random.secure();
    return List.generate(6, (_) => r.nextInt(10)).join();
  }

  static Future<List<String>> _alamatLokal() async {
    try {
      final ifs = await NetworkInterface.list(
          type: InternetAddressType.IPv4, includeLoopback: false);
      int skor(NetworkInterface i) {
        final n = i.name.toLowerCase();
        if (n.startsWith('wlan') || n.startsWith('wifi')) return 0;
        if (n.startsWith('eth')) return 1;
        return 2;
      }

      ifs.sort((a, b) => skor(a).compareTo(skor(b)));
      return [
        for (final i in ifs)
          for (final a in i.addresses)
            if (!a.isLoopback && !a.isLinkLocal) a.address,
      ];
    } catch (_) {
      return const [];
    }
  }

  // ─── Routing ─────────────────────────────────────────────────────

  Future<void> _tangani(HttpRequest req) async {
    final res = req.response;
    res.headers
      ..set('Cache-Control', 'no-store')
      ..set('X-Content-Type-Options', 'nosniff')
      ..set('Referrer-Policy', 'no-referrer');
    try {
      final path = req.uri.path;
      final m = req.method;
      if (m == 'GET' && (path == '/' || path == '/index.html')) {
        return await _kirimAset(
            res, 'assets/web/remote.html', ContentType.html);
      }
      if (m == 'GET' && path == '/amiri.ttf') {
        res.headers.set('Cache-Control', 'max-age=86400');
        return await _kirimAset(
            res, 'assets/fonts/Amiri-Regular.ttf', ContentType('font', 'ttf'));
      }
      if (m == 'POST' && path == '/api/login') return await _login(req);
      if (!path.startsWith('/api/')) {
        return _json(res, 404, {'error': 'tidak ada'});
      }

      // ── Semua API di bawah ini butuh PIN ──
      if (!_cekPin(req)) return;

      switch ((m, path)) {
        case ('GET', '/api/state'):
          return await _state(res);
        case ('GET', '/api/kota'):
          return _json(res, 200, [
            for (final k in daftarKota) {'n': k.nama, 'p': k.provinsi},
          ]);
        case ('PUT', '/api/config'):
          return await _simpanConfig(req);
        case ('POST', '/api/lokasi'):
          return await _simpanLokasi(req);
        case ('POST', '/api/upload'):
          return await _upload(req);
        case ('GET', '/api/media'):
          return await _media(req);
        case ('POST', '/api/audio/test'):
          return await _tesAudio(req);
        case ('POST', '/api/audio/stop'):
          await AzanAudioService.instance.stop();
          return _json(res, 200, {'ok': true});
      }
      return _json(res, 404, {'error': 'tidak ada'});
    } catch (e, st) {
      debugPrint('❌ [REMOTE] ${req.method} ${req.uri.path}: $e\n$st');
      try {
        _json(res, 500, {'error': 'Terjadi kesalahan di TV: $e'});
      } catch (_) {}
    }
  }

  // ─── Auth ────────────────────────────────────────────────────────

  String _ip(HttpRequest req) =>
      req.connectionInfo?.remoteAddress.address ?? '?';

  /// null bila tidak terkunci, atau sisa waktu kunci.
  Duration? _sisaKunci(String ip) {
    final p = _gagal[ip];
    if (p?.sampai == null) return null;
    final sisa = p!.sampai!.difference(DateTime.now());
    if (sisa.isNegative) {
      _gagal.remove(ip);
      return null;
    }
    return sisa;
  }

  bool _pinBenar(String? kandidat) {
    if (kandidat == null || kandidat.length != _pin.length) return false;
    var beda = 0;
    for (var i = 0; i < _pin.length; i++) {
      beda |= kandidat.codeUnitAt(i) ^ _pin.codeUnitAt(i);
    }
    return beda == 0;
  }

  /// Catat percobaan salah; true bila IP baru saja dikunci.
  void _catatGagal(String ip) {
    final p = _gagal.putIfAbsent(ip, () => _Percobaan());
    p.jumlah++;
    if (p.jumlah >= _maxPercobaan) {
      p.sampai = DateTime.now().add(_lamaKunci);
      p.jumlah = 0;
    }
  }

  bool _cekPin(HttpRequest req) {
    final ip = _ip(req);
    final kunci = _sisaKunci(ip);
    if (kunci != null) {
      _json(req.response, 429, {
        'error': 'Terlalu banyak PIN salah. Coba lagi '
            '${(kunci.inSeconds / 60).ceil()} menit lagi.',
      });
      return false;
    }
    if (_pinBenar(req.headers.value('x-pin'))) return true;
    _catatGagal(ip);
    _json(req.response, 401, {'error': 'PIN salah atau sudah diganti.'});
    return false;
  }

  Future<void> _login(HttpRequest req) async {
    final ip = _ip(req);
    final kunci = _sisaKunci(ip);
    if (kunci != null) {
      return _json(req.response, 429, {
        'error': 'Terlalu banyak PIN salah. Coba lagi '
            '${(kunci.inSeconds / 60).ceil()} menit lagi.',
      });
    }
    final body = await _bacaJson(req);
    final kandidat = (body is Map ? body['pin'] : null)?.toString();
    if (_pinBenar(kandidat)) {
      _gagal.remove(ip);
      return _json(req.response, 200, {'ok': true});
    }
    _catatGagal(ip);
    _json(req.response, 401, {'error': 'PIN salah. Lihat PIN di TV.'});
  }

  // ─── Handlers ────────────────────────────────────────────────────

  Future<void> _state(HttpResponse res) async {
    final cfg = await DisplayPrefs.load();
    final lok = _lokasi;
    _json(res, 200, {
      'config': cfg.toJson(),
      'isTv': DeviceProfile.isTv,
      'audio': AzanAudioService.instance.sedangDiputar.value,
      'lokasi': lok == null
          ? null
          : {
              'nama': lok.locationName,
              'lat': lok.latitude,
              'lon': lok.longitude,
              'elev': lok.elevation,
              'tz': lok.timezoneOffset,
              'kota': lok.useListLokasi ? lok.selectedKotaNama : null,
              'gps': lok.useAutoLocation,
            },
    });
  }

  Future<void> _simpanConfig(HttpRequest req) async {
    final body = await _bacaJson(req);
    if (body is! Map<String, dynamic>) {
      return _json(req.response, 400, {'error': 'Format data salah.'});
    }
    final DisplayConfig baru;
    try {
      baru = DisplayConfig.fromJson(body);
    } catch (e) {
      return _json(req.response, 400, {'error': 'Data tidak valid: $e'});
    }
    // Item berita diisi otomatis oleh TV (screenshot harian): selalu
    // pakai versi terbaru di TV, bukan salinan lama dari HP.
    final lama = await DisplayPrefs.load();
    final beritaTv = {
      for (final i in lama.contentSlideItems)
        if (i.type == ContentSlideType.berita) i.id: i,
    };
    final items = [
      for (final i in baru.contentSlideItems)
        if (i.type != ContentSlideType.berita)
          i
        else if (beritaTv.containsKey(i.id))
          beritaTv[i.id]!,
    ];
    for (final b in beritaTv.values) {
      if (!items.any((i) => i.id == b.id)) items.add(b);
    }
    final hasil = baru.copyWith(contentSlideItems: items);
    await DisplayPrefs.save(hasil);
    versiKonfigurasi.value++;
    _json(req.response, 200, {'ok': true, 'config': hasil.toJson()});
  }

  Future<void> _simpanLokasi(HttpRequest req) async {
    final lok = _lokasi;
    if (lok == null) {
      return _json(req.response, 503, {'error': 'Lokasi belum siap.'});
    }
    final body = await _bacaJson(req);
    if (body is! Map) {
      return _json(req.response, 400, {'error': 'Format data salah.'});
    }
    final namaKota = body['kota'] as String?;
    if (namaKota != null) {
      final prov = body['provinsi'] as String?;
      final kota = daftarKota.where(
          (k) => k.nama == namaKota && (prov == null || k.provinsi == prov));
      if (kota.isEmpty) {
        return _json(req.response, 404, {'error': 'Kota tidak ditemukan.'});
      }
      await lok.setUseListLokasi(true);
      await lok.setKotaDariList(kota.first);
    } else {
      double? angka(String k) => (body[k] as num?)?.toDouble();
      final lat = angka('lat'), lon = angka('lon');
      if (lat == null || lon == null || lat.abs() > 90 || lon.abs() > 180) {
        return _json(req.response, 400, {'error': 'Koordinat tidak valid.'});
      }
      await lok.setUseListLokasi(false);
      if (!DeviceProfile.isTv) await lok.setAutoLocation(false);
      await lok.setManualLatitude(lat);
      await lok.setManualLongitude(lon);
      final elev = angka('elev');
      if (elev != null) await lok.setManualElevation(elev);
      final tz = angka('tz');
      if (tz != null && tz.abs() <= 14) await lok.setManualTimezoneOffset(tz);
      final nama = (body['nama'] as String?)?.trim();
      if (nama != null && nama.isNotEmpty) {
        await lok.setManualLocationName(nama);
      }
    }
    versiKonfigurasi.value++;
    await _state(req.response);
  }

  Future<void> _upload(HttpRequest req) async {
    final jenis = req.uri.queryParameters['jenis']; // gambar | audio
    final ext = (req.uri.queryParameters['ext'] ?? '').toLowerCase();
    final bolehExt = jenis == 'gambar'
        ? _ekstensiGambar
        : jenis == 'audio'
            ? _ekstensiAudio
            : const <String>{};
    if (!bolehExt.contains(ext)) {
      return _json(
          req.response, 400, {'error': 'Jenis berkas tidak didukung.'});
    }
    final batas = jenis == 'gambar' ? _maxGambar : _maxAudio;
    final bytes = await _bacaBytes(req, batas);
    if (bytes == null) {
      return _json(req.response, 413, {
        'error': 'Berkas terlalu besar (maks. ${batas ~/ (1024 * 1024)} MB).'
      });
    }
    if (bytes.isEmpty) {
      return _json(req.response, 400, {'error': 'Berkas kosong.'});
    }
    final dir = await _folderUnggahan();
    final f = File('${dir.path}/${const Uuid().v4()}.$ext');
    await f.writeAsBytes(bytes, flush: true);
    _json(req.response, 200, {'path': f.path});
  }

  /// Pratinjau gambar di panel HP. Hanya berkas gambar di folder milik
  /// aplikasi yang boleh dibaca.
  Future<void> _media(HttpRequest req) async {
    final p = req.uri.queryParameters['path'];
    if (p == null) return _json(req.response, 400, {'error': 'path kosong'});
    final f = File(p);
    final ext = p.split('.').last.toLowerCase();
    final real = await f.exists() ? await f.resolveSymbolicLinks() : null;
    if (real == null ||
        !_ekstensiGambar.contains(ext) ||
        !await _diFolderAplikasi(real)) {
      return _json(req.response, 404, {'error': 'tidak ada'});
    }
    req.response.headers.contentType =
        ContentType('image', ext == 'jpg' ? 'jpeg' : ext);
    req.response.headers.set('Cache-Control', 'max-age=3600');
    await req.response.addStream(File(real).openRead());
    await req.response.close();
  }

  Future<void> _tesAudio(HttpRequest req) async {
    final body = await _bacaJson(req);
    final cfg = await DisplayPrefs.load();
    final m = body is Map ? body : const {};
    final vol = (m['volume'] as num?)?.round() ?? cfg.azanVolume;
    final path = m['path'] as String?;
    await AzanAudioService.instance.playAzan(
      label: 'Tes azan',
      volume: vol,
      filePath: path ?? cfg.azanAudioPath,
    );
    _json(req.response, 200, {'ok': true});
  }

  // ─── Utilitas ────────────────────────────────────────────────────

  Future<Directory> _folderUnggahan() async {
    final docs = await getApplicationDocumentsDirectory();
    final d = Directory('${docs.path}/unggahan_hp');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<bool> _diFolderAplikasi(String path) async {
    final akar = <String>[];
    for (final f in [
      getApplicationDocumentsDirectory,
      getApplicationSupportDirectory,
      getTemporaryDirectory,
    ]) {
      try {
        akar.add((await f()).resolveSymbolicLinksSync());
      } catch (_) {}
    }
    try {
      // Hasil ImagePicker disimpan di cache aplikasi.
      akar.add(File((await getApplicationDocumentsDirectory()).path)
          .parent
          .resolveSymbolicLinksSync());
    } catch (_) {}
    return akar.any((a) => path.startsWith('$a/'));
  }

  Future<void> _kirimAset(
      HttpResponse res, String aset, ContentType type) async {
    final data = await rootBundle.load(aset);
    res.headers.contentType = type;
    res.add(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    await res.close();
  }

  void _json(HttpResponse res, int code, Object? body) {
    res.statusCode = code;
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(body));
    res.close();
  }

  Future<Uint8List?> _bacaBytes(HttpRequest req, int batas) async {
    if (req.contentLength > batas) return null;
    final b = BytesBuilder(copy: false);
    await for (final chunk in req) {
      b.add(chunk);
      if (b.length > batas) return null;
    }
    return b.takeBytes();
  }

  Future<Object?> _bacaJson(HttpRequest req) async {
    final bytes = await _bacaBytes(req, _maxJson);
    if (bytes == null || bytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }
  }
}

class _Percobaan {
  int jumlah = 0;
  DateTime? sampai;
}
