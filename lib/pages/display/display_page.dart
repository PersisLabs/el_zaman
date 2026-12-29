// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/display_page.dart
//
// Tanggung jawab file ini SEKARANG hanya:
//   • State management: jam berjalan, data waktu salat, config
//   • Membuka halaman pengaturan
//   • Layar fullscreen Azan/Iqamah (bukan bagian dari "template" —
//     ia menggantikan SEMUA template saat aktif)
//   • Router tipis: pilih widget template mana yang dirender
// Logika visual tiap template landscape ada di templates/*.dart.
// Portrait tetap di sini karena tidak terikat pada layoutTemplate
// (selalu memakai identitas "Klasik", lihat isKlasikEffective).
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:persis_times/persis_times.dart';

import '../../providers/location_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/notification_service.dart';
import '../../services/prayer_notification_scheduler.dart';
import '../../utils/device_profile.dart';

import 'display_settings_grid.dart';
import 'models/display_config.dart';
import 'services/azan_audio_service.dart';
import 'services/display_prefs.dart';
import 'services/remote_config_server.dart';
import 'widgets/display_background_layer.dart';
import 'widgets/ornaments.dart';
import 'zones/header_zone.dart';
import 'zones/salat_bar_zone.dart';
import 'zones/running_text_zone.dart';
import 'panels/info_panel.dart';
import 'widgets/content_slide_panel.dart';
import 'templates/klasik_template.dart';
import 'templates/sidebar_jam_template.dart';

// Re-export supaya file lain bisa import dari display_page.dart
export 'models/display_config.dart';

// ─── Isolate ──────────────────────────────────────────────────────

class DisplayIsolateInput {
  final int day, month, year;
  final double gLon, gLat, elev, tmZn;
  final PrayerMethod prayerMethod;
  final Map<String, int> ihtyMap;
  final String kalenderKey;

  const DisplayIsolateInput({
    required this.day,
    required this.month,
    required this.year,
    required this.gLon,
    required this.gLat,
    required this.elev,
    required this.tmZn,
    required this.prayerMethod,
    required this.ihtyMap,
    required this.kalenderKey,
  });
}

class DisplayIsolateResult {
  final List<Map<String, dynamic>> waktuSalat;
  final String tanggalHijriah;

  const DisplayIsolateResult({
    required this.waktuSalat,
    required this.tanggalHijriah,
  });
}

DisplayIsolateResult _hitungDisplayIsolate(DisplayIsolateInput input) {
  final ss = SalatService();
  final cs = CalendarService();
  final mf = MathFunction();

  final result = ss.waktuSalatHarian(
    tglM: input.day,
    blnM: input.month,
    thnM: input.year,
    gLon: input.gLon,
    gLat: input.gLat,
    elev: input.elev,
    tmZn: input.tmZn,
    prayerMethod: input.prayerMethod,
    ihtySubuh: input.ihtyMap['Subuh'] ?? 2,
    ihtySyuruk: input.ihtyMap['Syuruq'] ?? -2,
    ihtyZuhur: input.ihtyMap['Zuhur'] ?? 2,
    ihtyAsar: input.ihtyMap['Asar'] ?? 2,
    ihtyMagrib: input.ihtyMap['Magrib'] ?? 2,
    ihtyIsya: input.ihtyMap['Isya'] ?? 2,
  );

  String fmt(SalatValue v) => v.isNormal
      ? mf.dhhm(v.time!, optResult: 'HH:MM', posNegSign: '', minDecPlaces: 0)
      : v.status.label;

  String fmtNisfu(SalatValue v) => v.isNormal
      ? mf.dhhm(v.time! % 24,
          optResult: 'HH:MM', posNegSign: '', minDecPlaces: 0)
      : v.status.label;

  final waktuSalat = <Map<String, dynamic>>[
    {'nama': 'Subuh', 'jam': fmt(result.subuh), 'aktif': false},
    {'nama': 'Syuruk', 'jam': fmt(result.syuruk), 'aktif': false},
    {'nama': 'Duha', 'jam': fmt(result.duha), 'aktif': false},
    {'nama': 'Zuhur', 'jam': fmt(result.zuhur), 'aktif': false},
    {'nama': 'Asar', 'jam': fmt(result.asar), 'aktif': false},
    {'nama': 'Magrib', 'jam': fmt(result.magrib), 'aktif': false},
    {'nama': 'Isya', 'jam': fmt(result.isya), 'aktif': false},
    {'nama': 'Akhir Isya', 'jam': fmtNisfu(result.nisfuLail), 'aktif': false},
  ];

  final raw = input.kalenderKey == 'turki'
      ? cs.serviceKalenderHijriahTURKI(input.day, input.month, input.year)
      : cs.serviceKalenderHijriahMABIMS(input.day, input.month, input.year);
  final parts = raw.split('|');
  final hijri = parts.length > 1 ? parts[1].trim() : raw.trim();

  return DisplayIsolateResult(waktuSalat: waktuSalat, tanggalHijriah: hijri);
}

// ─── Display Page ─────────────────────────────────────────────────

class DisplayPage extends StatefulWidget {
  const DisplayPage({super.key});

  @override
  State<DisplayPage> createState() => _DisplayPageState();
}

class _DisplayPageState extends State<DisplayPage> {
  DisplayConfig _config = const DisplayConfig();
  int _infoPanelKey = 0;

  DateTime _now = DateTime.now();
  List<Map<String, dynamic>> _waktuSalat = [];
  String _tanggalHijriah = '';
  bool _isCalculating = false;

  DateTime? _lastCalcDate;
  String? _lastCalcHash;

  Timer? _clockTimer;

  /// Azan yang sudah dibunyikan hari ini (kunci: tanggal + nama waktu),
  /// supaya satu waktu salat hanya diazankan sekali.
  final Set<String> _azanSudah = {};

  /// Status countdown iqamah pada detik sebelumnya, untuk mendeteksi
  /// saat hitung mundur selesai (→ bunyi tanda iqamah).
  IqamahCountdownState? _iqamahSebelumnya;

  final _audio = AzanAudioService.instance;

  static final Set<LogicalKeyboardKey> _tombolHentikanSuara = {
    LogicalKeyboardKey.select,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.gameButtonA,
    LogicalKeyboardKey.goBack,
    LogicalKeyboardKey.escape,
    LogicalKeyboardKey.mediaStop,
    LogicalKeyboardKey.mediaPlayPause,
    LogicalKeyboardKey.mediaPause,
  };

  @override
  void initState() {
    super.initState();
    _loadConfig();
    _enterFullscreen();
    RemoteConfigServer.instance.versiKonfigurasi.addListener(_onUbahDariHp);

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
      _checkAndRecalc();
      _cekSuara();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hitungData();
      _applyOrientation();
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _audio.stop();
    RemoteConfigServer.instance.versiKonfigurasi.removeListener(_onUbahDariHp);
    _exitFullscreen();
    _restoreOrientation();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    final cfg = await DisplayPrefs.load();
    if (!mounted) return;
    setState(() => _config = cfg);
    _applyOrientation();
  }

  /// Pengaturan diubah dari HP → terapkan langsung tanpa restart.
  Future<void> _onUbahDariHp() async {
    final cfg = await DisplayPrefs.load();
    if (!mounted) return;
    setState(() {
      _config = cfg;
      _infoPanelKey++;
    });
    _applyOrientation();
    _lastCalcHash = null; // lokasi bisa saja ikut berubah
    _hitungData();
  }

  void _applyOrientation() {
    // Layar TV selalu landscape — abaikan pilihan portrait.
    if (DeviceProfile.isTv ||
        _config.orientation == DisplayOrientation.landscape) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
  }

  // ── Suara azan & tanda iqamah ──────────────────────────────────

  void _cekSuara() {
    final cfg = _config;
    if (_waktuSalat.isEmpty) return;

    final nama = azanJatuhTempo(waktuSalat: _waktuSalat, now: _now);
    if (nama != null) {
      final kunci = '${_now.year}-${_now.month}-${_now.day}-$nama';
      if (_azanSudah.add(kunci)) {
        if (_azanSudah.length > 12) _azanSudah.remove(_azanSudah.first);
        if (cfg.azanBersuaraUntuk(nama)) {
          final jumat = _now.weekday == DateTime.friday && nama == 'Zuhur';
          _audio.playAzan(
            label: jumat ? 'Azan Jumat' : 'Azan $nama',
            volume: cfg.azanVolume,
            filePath: cfg.audioAzanUntuk(nama),
          );
        }
      }
    }

    final iqamah =
        computeIqamahState(waktuSalat: _waktuSalat, now: _now, config: cfg);
    final sebelum = _iqamahSebelumnya;
    _iqamahSebelumnya = iqamah;
    // Hitung mundur baru saja habis (bukan karena pengaturan diubah).
    if (sebelum != null &&
        iqamah == null &&
        sebelum.sisa.inSeconds <= 3 &&
        cfg.iqamahBeepAktif) {
      _audio.playBeep(volume: cfg.azanVolume);
    }
  }

  void _restoreOrientation() {
    SystemChrome.setPreferredOrientations(DeviceProfile.defaultOrientations);
  }

  void _enterFullscreen() =>
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  void _exitFullscreen() =>
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  void _checkAndRecalc() {
    // Lokasi belum siap saat layar dibuka (mis. masih menunggu GPS) →
    // coba lagi tiap detik sampai jadwal terisi. _hitungData() sendiri
    // langsung keluar bila lokasi belum siap atau sedang menghitung.
    if (_lastCalcDate == null || _waktuSalat.isEmpty) {
      _hitungData();
      return;
    }
    final now = DateTime.now();
    if (now.day != _lastCalcDate!.day ||
        now.month != _lastCalcDate!.month ||
        now.year != _lastCalcDate!.year) {
      _hitungData();
    }
  }

  Future<void> _hitungData() async {
    final loc = context.read<LocationProvider>();
    final settings = context.read<SettingsProvider>();
    if (_isCalculating) return;
    if (!loc.ready) return;

    final tz = settings.useDST ? loc.timezoneOffset + 1 : loc.timezoneOffset;
    final hash = '${loc.latitude.toStringAsFixed(4)}:'
        '${loc.longitude.toStringAsFixed(4)}:${settings.versiSalat}:$tz';

    final now = DateTime.now();
    if (_lastCalcDate?.day == now.day &&
        _lastCalcDate?.month == now.month &&
        _lastCalcDate?.year == now.year &&
        _lastCalcHash == hash &&
        _waktuSalat.isNotEmpty) {
      return;
    }

    setState(() => _isCalculating = true);
    try {
      final result = await compute(
        _hitungDisplayIsolate,
        DisplayIsolateInput(
          day: now.day,
          month: now.month,
          year: now.year,
          gLon: loc.longitude,
          gLat: loc.latitude,
          elev: settings.useElevationCorrection ? loc.elevation : 0,
          tmZn: tz,
          prayerMethod: settings.prayerMethod,
          ihtyMap: settings.ihtiyath,
          kalenderKey: settings.kalenderKey,
        ),
      );
      if (!mounted) return;
      setState(() {
        _waktuSalat = result.waktuSalat;
        _tanggalHijriah = result.tanggalHijriah;
        _lastCalcDate = now;
        _lastCalcHash = hash;
      });

      unawaited(schedulePrayerNotifications(
        waktuSalat: result.waktuSalat,
        notifService: context.read<NotificationService>(),
        notifikasiEnabled: settings.notifikasiEnabled,
        // Suara azan sudah diputar layar display → notifikasi senyap
        // supaya tidak terdengar dobel.
        adzanBersuara: !_config.azanSuaraAktif,
      ));
    } catch (e, st) {
      debugPrint('❌ Display hitung error: $e $st');
    } finally {
      if (mounted) setState(() => _isCalculating = false);
    }
  }

  Future<void> _openSettings() async {
    _exitFullscreen();

    final newConfig = await Navigator.of(context).push<DisplayConfig>(
      MaterialPageRoute(
        builder: (_) => DisplaySettingsGridPage(
          config: _config,
          isInitialSetup: false,
        ),
      ),
    );

    if (newConfig != null) {
      if (!mounted) return;

      setState(() {
        _config = newConfig;
        _infoPanelKey++;
      });
      _applyOrientation();
      _lastCalcHash = null;

      _hitungData();
    }

    _enterFullscreen();
  }

  // ─── Build ───────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocationProvider>();
    final size = MediaQuery.of(context).size;
    final isLand = size.width > size.height;
    final cfg = _config;
    final th = cfg.theme;

    // ── Klasik & Portrait pakai warna tema (th.background). ──
    // Sidebar & Jam (landscape) pakai hitam solid — didesain khusus
    // untuk kontras dengan kartu putih InfoPanel/ContentSlidePanel.
    // Template baru nanti tinggal tambah cabang serupa di sini kalau
    // perlu warna dasar berbeda.
    final isKlasikEffective =
        !isLand || cfg.layoutTemplate == DisplayLayoutTemplate.klasik;
    final pageBgColor =
        isKlasikEffective || th.isLight ? th.background : Colors.black;

    final overscan = DeviceProfile.isTv ? cfg.tvOverscan.fraction : 0.0;
    final overscanPadding = EdgeInsets.symmetric(
      horizontal: size.width * overscan,
      vertical: size.height * overscan,
    );

    final isSidebarJamLandscape =
        isLand && cfg.layoutTemplate == DisplayLayoutTemplate.sidebarJam;

    final azanState =
        computeAzanState(waktuSalat: _waktuSalat, now: _now, config: cfg);
    final iqamah = azanState != null
        ? null
        : computeIqamahState(waktuSalat: _waktuSalat, now: _now, config: cfg);

    // Remote TV: tombol OK / Enter / Menu membuka pengaturan, karena
    // tombol gear kecil di pojok tidak bisa dijangkau dengan D-pad.
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        // Fokus keyboard bisa tetap tertinggal di halaman ini walau
        // pengaturan sudah terbuka di atasnya — abaikan tombol bila
        // display bukan halaman teratas (mencegah pengaturan terbuka
        // berlapis saat OK ditekan berulang).
        if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
          return KeyEventResult.ignored;
        }
        // Saat azan/tanda diputar, OK / Back / tombol media menghentikan
        // suara (bukan membuka pengaturan).
        if (_audio.isPlaying &&
            _tombolHentikanSuara.contains(event.logicalKey)) {
          _audio.stop();
          return KeyEventResult.handled;
        }
        final keys = {
          LogicalKeyboardKey.select,
          LogicalKeyboardKey.enter,
          LogicalKeyboardKey.numpadEnter,
          LogicalKeyboardKey.contextMenu,
          LogicalKeyboardKey.gameButtonA,
        };
        if (keys.contains(event.logicalKey)) {
          _openSettings();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: PopScope(
        // Tombol Back saat azan diputar → hentikan suara, jangan keluar.
        canPop: !_audio.isPlaying,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _audio.stop();
        },
        child: Scaffold(
          backgroundColor: pageBgColor,
          body: Stack(
            children: [
              // ── Background GLOBAL: untuk Klasik & Portrait. Sidebar & ──
              // Jam landscape menggambar background sendiri di dalam
              // kolom kontennya (lihat SidebarJamTemplate).
              if (!isSidebarJamLandscape)
                DisplayBackgroundLayer(config: cfg, pageBgColor: pageBgColor),

              // ── Konten di dalam margin aman overscan (khusus TV). Latar ──
              // di atas tetap memenuhi layar, jadi tepi yang terpotong TV
              // lama hanya berisi latar, bukan jadwal/tombol.
              Positioned.fill(
                child: Padding(
                  padding: overscanPadding,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (azanState != null)
                        _buildAzanFullscreen(azanState)
                      else if (iqamah != null)
                        _buildIqamahFullscreen(iqamah)
                      else
                        isLand
                            ? _buildLandscapeRouter(cfg, loc)
                            : _buildPortrait(cfg, th, loc),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: GestureDetector(
                          onTap: _openSettings,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.3),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.15),
                              ),
                            ),
                            child: Icon(Icons.settings_outlined,
                                color: Colors.white.withValues(alpha: 0.45),
                                size: 12),
                          ),
                        ),
                      ),
                      _buildIndikatorSuara(),
                      if (_isCalculating)
                        Positioned(
                          bottom: (cfg.runningTextAktif &&
                                  iqamah == null &&
                                  azanState == null)
                              ? 44
                              : 8,
                          child: SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: DisplayThemeModeExt.gold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Penanda kecil di bawah layar selama azan / tanda diputar. Ketuk
  /// (layar sentuh) atau tekan OK (remote) untuk menghentikan.
  Widget _buildIndikatorSuara() {
    return ValueListenableBuilder<String?>(
      valueListenable: _audio.sedangDiputar,
      builder: (context, label, _) {
        if (label == null) return const SizedBox.shrink();
        // Menutupi pita teks berjalan di dasar layar — selama azan,
        // pengumuman berjalan tidak penting, sedangkan jadwal tetap
        // terlihat.
        return Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GestureDetector(
            onTap: _audio.stop,
            child: Container(
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF0D0C0A),
                border: Border(
                    top: BorderSide(
                        color: Iluminasi.gold.withValues(alpha: 0.8),
                        width: 1)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.volume_up_rounded,
                    color: Iluminasi.goldLight, size: 18),
                const SizedBox(width: 10),
                Text(
                  DeviceProfile.isTv
                      ? '$label  ·  tekan OK untuk menghentikan'
                      : '$label  ·  ketuk untuk menghentikan',
                  style: const TextStyle(
                    fontFamily: Iluminasi.sans,
                    fontSize: 13,
                    color: Iluminasi.ivory,
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  // ── Router Landscape ───────────────────────────────────────────
  //
  // Cuma memilih WIDGET template mana yang dirender dan mengoper
  // data yang dibutuhkan. Nambah template baru = tambah 1 case di
  // switch ini + 1 file baru di templates/ — TIDAK menyentuh file
  // template lain yang sudah ada.
  Widget _buildLandscapeRouter(DisplayConfig cfg, LocationProvider loc) {
    return switch (cfg.layoutTemplate) {
      DisplayLayoutTemplate.klasik => KlasikTemplate(
          now: _now,
          config: cfg,
          waktuSalat: _waktuSalat,
          tanggalHijriah: _tanggalHijriah,
          loc: loc,
          infoPanelKey: _infoPanelKey,
        ),
      DisplayLayoutTemplate.sidebarJam => SidebarJamTemplate(
          now: _now,
          config: cfg,
          waktuSalat: _waktuSalat,
          tanggalHijriah: _tanggalHijriah,
          loc: loc,
          infoPanelKey: _infoPanelKey,
        ),
    };
  }

  /// Baris petugas di layar azan/iqamah: "Khatib · Imam" untuk Jumat,
  /// "Imam" untuk salat lain. Kosong bila belum diisi / dimatikan.
  Widget _petugasFullscreen({required String nama, required bool jumat}) {
    if (!_config.petugasAktif) return const SizedBox.shrink();
    const darkText = Color(0xFF1A2B2A);
    const goldInk = Color(0xFF7A5A1E);
    final bagian = <(String, String)>[];
    if (jumat) {
      final j = jumatTerdekat(_config.jadwalJumat, _now);
      final hariIni = DateTime(_now.year, _now.month, _now.day);
      if (j != null && j.tanggal == hariIni) {
        if (j.khatib.trim().isNotEmpty) bagian.add(('Khatib', j.khatib.trim()));
        if (j.imam.trim().isNotEmpty) bagian.add(('Imam', j.imam.trim()));
      }
    } else {
      final imam = imamUntuk(
        nama: nama,
        now: _now,
        jadwalJumat: _config.jadwalJumat,
        imamRawatib: _config.imamRawatib,
      );
      if (imam != null) bagian.add(('Imam', imam));
    }
    if (bagian.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 28,
        runSpacing: 4,
        children: [
          for (final (peran, n) in bagian)
            Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: '$peran  ',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    color: darkText.withValues(alpha: 0.6),
                  ),
                ),
                TextSpan(
                  text: n,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: goldInk,
                  ),
                ),
              ]),
            ),
        ],
      ),
    );
  }

  // ── Fullscreen Jendela Azan ────────────────────────────────────
  Widget _buildAzanFullscreen(AzanWindowState azan) {
    const darkText = Color(0xFF1A2B2A);
    // Emas tua: tetap terbaca di atas bingkai berlatar terang.
    const goldInk = Color(0xFF7A5A1E);

    return _IslamicFrameScreen(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'حَيَّ عَلَى الصَّلَاةِ',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 64,
              fontWeight: FontWeight.w700,
              color: goldInk,
              height: 1.6,
            ),
          ),
          const SizedBox(
            width: 260,
            child: GoldRule(color: goldInk, starSize: 10),
          ),
          const SizedBox(height: 16),
          Text(
            azan.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Amiri',
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: darkText,
              height: 1.2,
            ),
          ),
          if (_config.namaMasjid.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _config.namaMasjid,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 18,
                color: darkText.withValues(alpha: 0.7),
              ),
            ),
          ],
          if (azan.isJumat) _petugasFullscreen(nama: 'Zuhur', jumat: true),
          const SizedBox(height: 32),
          Text(
            'Mari bersiap melaksanakan ibadah salat',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: darkText.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIqamahFullscreen(IqamahCountdownState iqamah) {
    const darkText = Color(0xFF1A2B2A);
    // Emas tua: tetap terbaca di atas bingkai berlatar terang.
    const goldInk = Color(0xFF7A5A1E);
    final d = iqamah.sisa.isNegative ? Duration.zero : iqamah.sisa;
    final mins = d.inMinutes;
    final secs = d.inSeconds % 60;

    return _IslamicFrameScreen(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'قَدْ قَامَتِ الصَّلَاةُ',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 48,
              fontWeight: FontWeight.w700,
              color: goldInk,
              height: 1.6,
            ),
          ),
          const SizedBox(
            width: 220,
            child: GoldRule(color: goldInk, starSize: 9),
          ),
          const SizedBox(height: 12),
          Text(
            iqamah.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Amiri',
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: darkText,
              height: 1.2,
            ),
          ),
          if (_config.namaMasjid.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _config.namaMasjid,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 18,
                color: darkText.withValues(alpha: 0.7),
              ),
            ),
          ],
          _petugasFullscreen(nama: iqamah.namaSalat, jumat: iqamah.isJumat),
          const SizedBox(height: 32),
          FixedDigits(
            '${mins.toString().padLeft(2, '0')}:'
            '${secs.toString().padLeft(2, '0')}',
            style: const TextStyle(
              fontFamily: 'Amiri',
              fontSize: 112,
              fontWeight: FontWeight.bold,
              color: goldInk,
              height: 1.0,
            ),
            digitWidth: 0.56,
            separatorWidth: 0.3,
          ),
          const SizedBox(height: 4),
          Text(
            'menit : detik',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: darkText.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  // ── Portrait (selalu mewakili identitas "Klasik") ──────────────
  // Belum dipecah ke templates/ karena tidak terikat pada
  // layoutTemplate (dipakai untuk SEMUA template saat portrait).
  // Kalau nanti ada template yang butuh portrait beda, baru relevan
  // dipecah jadi portrait_template.dart tersendiri.
  Widget _buildPortrait(
      DisplayConfig cfg, DisplayThemeMode th, LocationProvider loc) {
    return Column(children: [
      HeaderZone(
        now: _now,
        config: cfg,
        tanggalHijriah: _tanggalHijriah,
        locationName: loc.locationName,
        compact: true,
        latitude: loc.latitude,
        longitude: loc.longitude,
        elevation: loc.elevation,
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 3,
                child: InfoPanel(
                  key: ValueKey(_infoPanelKey),
                  now: _now,
                  config: cfg,
                  waktuSalat: _waktuSalat,
                  compact: true,
                ),
              ),
              Expanded(
                flex: 2,
                child: ContentSlidePanel(
                  key: ValueKey('content_portrait_$_infoPanelKey'),
                  config: cfg,
                  foregroundColor: Colors.white,
                  accentColor: th.activeColor,
                ),
              ),
            ],
          ),
        ),
      ),
      SalatBarZone(
        waktuSalat: _waktuSalat,
        now: _now,
        config: cfg,
        compact: true,
        height: (MediaQuery.of(context).size.height * 0.13)
            .clamp(SalatBarZone.heightFor(compact: true), 170.0),
      ),
      if (cfg.runningTextAktif) RunningTextZone(config: cfg),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════════
// FULLSCREEN ISLAMIC FRAME — dipakai untuk jendela Azan & Iqamah
// ═══════════════════════════════════════════════════════════════════

class _IslamicFrameScreen extends StatelessWidget {
  final Widget child;
  const _IslamicFrameScreen({required this.child});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/frame_azan_iqamah.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: Colors.white),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 24),
            child: Center(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
