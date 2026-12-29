// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/panels/info_panel.dart
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:persis_times/persis_times.dart';

import '../../../providers/location_provider.dart';
import '../../../providers/settings_provider.dart';
import '../models/display_config.dart';
import '../widgets/ornaments.dart';
import '../services/panel_cache.dart';
import '../panels/rotating_panel.dart'
    show PanelIsolateInput, PanelStaticData, GerhanaKontak, hitungPanelIsolate;

// ═══════════════════════════════════════════════════════════════════
// REALTIME ISOLATE — Posisi Matahari & Bulan
// ═══════════════════════════════════════════════════════════════════

class _RealtimeInput {
  final int day, month, year;
  final double hour;
  final double gLon, gLat, elev, tmZn;

  const _RealtimeInput({
    required this.day,
    required this.month,
    required this.year,
    required this.hour,
    required this.gLon,
    required this.gLat,
    required this.elev,
    required this.tmZn,
  });
}

class _RealtimeResult {
  final double sunAz, sunAlt;
  final double sunTopoRA, sunTopoDec, sunTopoLHA;
  final double sunTopoSD, sunEoT;
  final double moonAz, moonAlt, moonElong;
  final double moonTopoRA, moonTopoDec;
  final double moonTopoSD, moonTopoIllum;
  final String? moonRise, moonTransit, moonSet;

  const _RealtimeResult({
    required this.sunAz,
    required this.sunAlt,
    required this.sunTopoRA,
    required this.sunTopoDec,
    required this.sunTopoLHA,
    required this.sunTopoSD,
    required this.sunEoT,
    required this.moonAz,
    required this.moonAlt,
    required this.moonElong,
    required this.moonTopoRA,
    required this.moonTopoDec,
    required this.moonTopoSD,
    required this.moonTopoIllum,
    this.moonRise,
    this.moonTransit,
    this.moonSet,
  });
}

_RealtimeResult _hitungRealtimeIsolate(_RealtimeInput input) {
  final jdCalc = JulianDay();
  final dtCalc = DynamicalTime();
  final mf = MathFunction();
  final sunFunc = SunFunction();
  final moonFunc = MoonFunction();

  final jd =
      jdCalc.kmjd(input.day, input.month, input.year, input.hour, input.tmZn);
  final dT = dtCalc.deltaT(jd);

  final lon = input.gLon;
  final lat = input.gLat;
  final elev = input.elev;
  final tz = input.tmZn;
  final d = input.day;
  final m = input.month;
  final y = input.year;

  final sunTopoAz = sunFunc.sunTopocentricAzimuth(jd, dT, lon, lat, elev);
  final sunTopoAlt = sunFunc.sunTopocentricAltitude(
      jd, dT, lon, lat, elev, 1010.0, 10.0, 'htoc');
  final sunTopoRA =
      sunFunc.sunTopocentricRightAscension(jd, dT, lon, lat, elev);
  final sunTopoDec = sunFunc.sunTopocentricDeclination(jd, dT, lon, lat, elev);
  final sunTopoLHA =
      sunFunc.sunTopocentricLocalHourAngel(jd, dT, lon, lat, elev);
  final sunTopoSD = sunFunc.sunTopocentricSemidiameter(jd, dT, lon, lat, elev);
  final sunEoT = sunFunc.equationOfTime(jd, dT);

  final moonTopoAz = moonFunc.moonTopocentricAzimuth(jd, dT, lon, lat, elev);
  final moonTopoAlt = moonFunc.moonTopocentricAltitude(
      jd, dT, lon, lat, elev, 1010.0, 10.0, 'htoc');
  final moonGeoElong = moonFunc.moonSunGeocentricElongation(jd, dT);
  final moonTopoRA =
      moonFunc.moonTopocentricRightAscension(jd, dT, lon, lat, elev);
  final moonTopoDec =
      moonFunc.moonTopocentricDeclination(jd, dT, lon, lat, elev);
  final moonTopoSD =
      moonFunc.moonTopocentricSemidiameter(jd, dT, lon, lat, elev);
  final moonTopoIllum =
      moonFunc.moonTopocentricDiskIlluminatedFraction(jd, dT, lon, lat, elev) /
          100.0;

  String? moonRise, moonTransit, moonSet;
  try {
    final jd0 = jdCalc.kmjd(d, m, y, 0.0, 0.0);
    final rise =
        moonFunc.moonTransitRiseSet(d, m, y, lon, lat, elev, tz, 'RISE', 3);
    final transit =
        moonFunc.moonTransitRiseSet(d, m, y, lon, lat, elev, tz, 'TRANSIT', 3);
    final set =
        moonFunc.moonTransitRiseSet(d, m, y, lon, lat, elev, tz, 'SET', 3);
    String fmtRts(double val) {
      final jamDes =
          double.parse(jdCalc.jdkm(jd0 + (val - tz) / 24.0, tz, 'JAMDES'));
      return mf.dhhms(jamDes,
          optResult: 'HH:MM:SS', secDecPlaces: 0, posNegSign: '');
    }

    if (rise > 0) moonRise = fmtRts(rise);
    if (transit > 0) moonTransit = fmtRts(transit);
    if (set > 0) moonSet = fmtRts(set);
  } catch (_) {}

  return _RealtimeResult(
    sunAz: sunTopoAz,
    sunAlt: sunTopoAlt,
    sunTopoRA: sunTopoRA,
    sunTopoDec: sunTopoDec,
    sunTopoLHA: sunTopoLHA,
    sunTopoSD: sunTopoSD,
    sunEoT: sunEoT,
    moonAz: moonTopoAz,
    moonAlt: moonTopoAlt,
    moonElong: moonGeoElong,
    moonTopoRA: moonTopoRA,
    moonTopoDec: moonTopoDec,
    moonTopoSD: moonTopoSD,
    moonTopoIllum: moonTopoIllum,
    moonRise: moonRise,
    moonTransit: moonTransit,
    moonSet: moonSet,
  );
}

// ═══════════════════════════════════════════════════════════════════
// InfoPanel Widget
// ═══════════════════════════════════════════════════════════════════

class InfoPanel extends StatefulWidget {
  final DateTime now;
  final DisplayConfig config;
  final List<Map<String, dynamic>> waktuSalat;
  final bool compact;

  // ── BARU: dipanggil TEPAT SAAT rotasi internal (antar item/slide) ──
  // kembali ke item PERTAMA — artinya sudah menuntaskan satu putaran
  // penuh melewati semua item. Opsional (default null); kalau tidak
  // diisi, perilaku widget ini 100% sama seperti sebelumnya. Dipakai
  // oleh display_page.dart untuk menyelaraskan urutan tampil dengan
  // ContentSlidePanel (lihat _buildLandscapeSidebarJam).
  final VoidCallback? onCycleComplete;

  const InfoPanel({
    super.key,
    required this.now,
    required this.config,
    required this.waktuSalat,
    this.compact = false,
    this.onCycleComplete,
  });

  @override
  State<InfoPanel> createState() => _InfoPanelState();
}

class _InfoPanelState extends State<InfoPanel>
    with SingleTickerProviderStateMixin {
  PanelStaticData? _staticData;
  bool _isLoading = false;
  DateTime? _lastCalcDate;
  String? _lastKiblatMethod;
  String? _lastKalenderKey;

  double? _sunAz, _sunAlt;
  double? _sunGeoRA, _sunGeoDec, _sunGeoGHA, _sunGeoLHA;
  double? _sunTopoRA, _sunTopoDec, _sunTopoGHA, _sunTopoLHA;
  double? _sunTopoSD, _sunEoT;

  double? _moonAz, _moonAlt, _moonElong;
  double? _moonGeoRA, _moonGeoDec, _moonGeoGHA, _moonGeoLHA;
  double? _moonGeoHP, _moonGeoSD, _moonGeoPhase, _moonGeoIllum;
  double? _moonTopoRA, _moonTopoDec, _moonTopoGHA, _moonTopoLHA;
  double? _moonTopoSD, _moonTopoPhase, _moonTopoIllum;

  String? _moonRise, _moonTransit, _moonSet;

  int _realtimeTick = 0;
  bool _isRealtimeCalculating = false;

  int _itemIndex = 0;
  int _itemSeconds = 0;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  List<_InfoItem> _items = [];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut);
    _animCtrl.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadFromCache();
      _hitungStatic();
      _hitungRealtime();
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(InfoPanel old) {
    super.didUpdateWidget(old);
    if (widget.now.day != old.now.day) _hitungStatic();
    if (widget.now.second != old.now.second) {
      _hitungRealtime();
      _rebuildItems();
      _tickItem();
    }
  }

  void _tickItem() {
    if (_items.isEmpty) return;
    _itemSeconds++;
    if (_itemSeconds >= widget.config.slideDurationSeconds) {
      _itemSeconds = 0;
      _animCtrl.reverse().then((_) {
        if (!mounted) return;
        // ── Hitung index berikutnya DULU, baru setState — supaya ──
        // kita tahu persis kapan rotasi "kembali ke awal" (nextIndex
        // == 0), yaitu momen satu putaran penuh selesai.
        final nextIndex = (_itemIndex + 1) % _items.length;
        setState(() => _itemIndex = nextIndex);
        _animCtrl.forward();
        if (nextIndex == 0) {
          widget.onCycleComplete?.call();
        }
      });
    }
  }

  void _hitungRealtime() {
    _realtimeTick++;
    final bool shouldCompute = (_realtimeTick % 10 == 1) || _sunAz == null;
    if (!shouldCompute) return;
    if (_isRealtimeCalculating) return;

    try {
      final loc = context.read<LocationProvider>();
      final sets = context.read<SettingsProvider>();
      if (!loc.ready) return;

      final now = widget.now;
      final tmZn = sets.useDST ? loc.timezoneOffset + 1 : loc.timezoneOffset;
      final jamDes = now.hour + now.minute / 60.0 + now.second / 3600.0;

      _isRealtimeCalculating = true;
      compute(
        _hitungRealtimeIsolate,
        _RealtimeInput(
          day: now.day,
          month: now.month,
          year: now.year,
          hour: jamDes,
          gLon: loc.longitude,
          gLat: loc.latitude,
          elev: loc.elevation,
          tmZn: tmZn,
        ),
      ).then((result) {
        if (!mounted) return;
        setState(() {
          _sunAz = result.sunAz;
          _sunAlt = result.sunAlt;
          _sunTopoRA = result.sunTopoRA;
          _sunTopoDec = result.sunTopoDec;
          _sunTopoLHA = result.sunTopoLHA;
          _sunTopoSD = result.sunTopoSD;
          _sunEoT = result.sunEoT;
          _moonAz = result.moonAz;
          _moonAlt = result.moonAlt;
          _moonElong = result.moonElong;
          _moonTopoRA = result.moonTopoRA;
          _moonTopoDec = result.moonTopoDec;
          _moonTopoSD = result.moonTopoSD;
          _moonTopoIllum = result.moonTopoIllum;
          _moonRise = result.moonRise;
          _moonTransit = result.moonTransit;
          _moonSet = result.moonSet;
          _isRealtimeCalculating = false;
        });
        _rebuildItems();
      }).catchError((e) {
        _isRealtimeCalculating = false;
        debugPrint('Realtime isolate error: $e');
      });
    } catch (e) {
      _isRealtimeCalculating = false;
      debugPrint('Realtime error: $e');
    }
  }

  Future<void> _loadFromCache() async {
    try {
      final loc = context.read<LocationProvider>();
      final sets = context.read<SettingsProvider>();
      if (!loc.ready) return;
      final now = widget.now;
      final currentKalenderKey = sets.kalenderKey;
      final currentKiblatMethod = sets.kiblat;

      final cached = await PanelCache.load(
          date: now,
          gLon: loc.longitude,
          gLat: loc.latitude,
          azQiblat: sets.kiblat,
          kalenderKey: sets.kalenderKey);

      if (cached == null || !mounted) return;
      setState(() {
        _staticData = cached;
        _lastCalcDate = now;
        _lastKiblatMethod = currentKiblatMethod;
        _lastKalenderKey = currentKalenderKey;
      });
      _rebuildItems();
    } catch (e) {
      debugPrint('Cache load: $e');
    }
  }

  Future<void> _hitungStatic() async {
    if (_isLoading) return;
    final loc = context.read<LocationProvider>();
    final sets = context.read<SettingsProvider>();
    if (!loc.ready) return;

    final now = widget.now;
    final kiblatMethod = sets.kiblat;
    final kalenderKey = sets.kalenderKey;

    if (_lastCalcDate?.day == now.day &&
        _lastCalcDate?.month == now.month &&
        _lastCalcDate?.year == now.year &&
        _lastKiblatMethod == kiblatMethod &&
        _lastKalenderKey == kalenderKey &&
        _staticData != null) {
      return;
    }

    setState(() => _isLoading = true);
    try {
      final tz = sets.useDST ? loc.timezoneOffset + 1 : loc.timezoneOffset;
      final result = await compute(
        hitungPanelIsolate,
        PanelIsolateInput(
          day: now.day,
          month: now.month,
          year: now.year,
          gLon: loc.longitude,
          gLat: loc.latitude,
          elev: loc.elevation,
          tmZn: tz,
          kalenderKey: sets.kalenderKey,
          azQiblat: kiblatMethod,
        ),
      );
      if (!mounted) return;
      setState(() {
        _staticData = result;
        _lastCalcDate = now;
        _lastKiblatMethod = kiblatMethod;
        _lastKalenderKey = kalenderKey;
      });
      _rebuildItems();
      unawaited(PanelCache.save(
          data: result,
          date: now,
          gLon: loc.longitude,
          gLat: loc.latitude,
          azQiblat: kiblatMethod,
          kalenderKey: kalenderKey));
    } catch (e) {
      debugPrint('❌ InfoPanel static: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Rebuild items ──────────────────────────────────────────────
  void _rebuildItems() {
    final cfg = widget.config;
    final data = _staticData;
    final now = DateTime.now();
    final items = <_InfoItem>[];
    final activeKalenderKey = context.read<SettingsProvider>().kalenderKey;

    void addCD({
      required String judul,
      required String? tanggalM,
      required String? tanggalH,
      required DateTime? target,
      required Color color,
      required IconData icon,
      String? catatan,
    }) {
      if (target == null) return;
      final diff = target.difference(now);
      if (diff.inHours < -6) return;
      items.add(_InfoItem(
        type: _InfoType.countdown,
        judul: judul,
        tanggalM: tanggalM,
        tanggalH: tanggalH,
        target: target,
        diff: diff.isNegative ? Duration.zero : diff,
        color: color,
        icon: icon,
        catatan: catatan,
      ));
    }

    if (cfg.showRashdulQiblat && data?.rashdulQiblat != null) {
      final dt = data!.rashdulQiblat!;
      addCD(
        judul: 'Rashdul Qiblat',
        tanggalM: _fmtDatetime2(dt),
        tanggalH: _hijriLengkap(dt, kalenderKey: activeKalenderKey),
        target: dt,
        color: const Color(0xFF4FC3F7),
        icon: Icons.explore,
      );
    }

    if (data?.awalRamadhan != null) {
      final dt = data!.awalRamadhan!;
      addCD(
        judul: 'Awal Ramadhan',
        tanggalM: _fmtDate(dt),
        tanggalH:
            '1 Ramadhan ${_tahunHijriDari(dt, kalenderKey: activeKalenderKey)} H',
        target: dt,
        color: const Color(0xFF81C784),
        icon: Icons.nightlight_round,
      );
    }

    if (data?.idulFitri != null) {
      final dt = data!.idulFitri!;
      addCD(
        judul: 'Idul Fitri',
        tanggalM: _fmtDate(dt),
        tanggalH:
            '1 Syawal ${_tahunHijriDari(dt, kalenderKey: activeKalenderKey)} H',
        target: dt,
        color: DisplayThemeModeExt.gold,
        icon: Icons.star,
      );
    }

    if (data?.idulAdha != null) {
      final dt = data!.idulAdha!;
      addCD(
        judul: 'Idul Adha',
        tanggalM: _fmtDate(dt),
        tanggalH:
            '10 Zulhijjah ${_tahunHijriDari(dt, kalenderKey: activeKalenderKey)} H',
        target: dt,
        color: const Color(0xFFFF8A65),
        icon: Icons.celebration,
      );
    }

    // ── Gerhana: countdown + rincian kontak (multi-slide) ──────────
    // ── Gerhana: countdown + rincian kontak (multi-slide) ──────────
    if (cfg.showGerhana && data?.gerhanaNext != null) {
      final raw = data!.gerhanaLabel ?? 'Gerhana';
      final isPenumbral = raw.contains('|penumbral');
      final label = raw.split('|').first.trim();
      final dt = data.gerhanaNext!;
      final hijriGerhana = _hijriLengkap(dt, kalenderKey: activeKalenderKey);

      // Slide 1 — Countdown
      addCD(
        judul: label,
        tanggalM: _fmtDatetime(dt),
        tanggalH: hijriGerhana,
        target: dt,
        color: const Color(0xFFCE93D8),
        icon: Icons.brightness_3,
        catatan: isPenumbral
            ? 'Tidak ada syariat ibadah gerhana untuk jenis ini'
            : null,
      );

      final hasStats = data.gerhanaMagnitude != null ||
          data.gerhanaObscuration != null ||
          data.gerhanaDurasiGerhana != null ||
          data.gerhanaDurasiTotalitas != null;

      if (data.gerhanaKontak.isNotEmpty || hasStats) {
        // ── Rincian kontak, max per slide — TIDAK lagi ditumpuk ──
        // dengan statistik (itu penyebab slide pertama overflow
        // sementara slide sisanya nyaris kosong). Kalau di device
        // Antum masih terlalu penuh dengan angka ini, turunkan ke 3.
        const maxPerSlide = 4;
        final kontak = data.gerhanaKontak;
        final chunks = <List<GerhanaKontak>>[];
        for (int i = 0; i < kontak.length; i += maxPerSlide) {
          chunks.add(
              kontak.sublist(i, (i + maxPerSlide).clamp(0, kontak.length)));
        }

        // Total slide = jumlah chunk kontak + 1 slide statistik
        // TERPISAH di akhir (kalau datanya ada) — supaya beban tiap
        // slide rata, tidak ada yang kelebihan muatan.
        final totalSlide = chunks.length + (hasStats ? 1 : 0);

        for (int ci = 0; ci < chunks.length; ci++) {
          items.add(_InfoItem(
            type: _InfoType.gerhanaDetail,
            judul: label,
            color: const Color(0xFFCE93D8),
            icon: Icons.brightness_3,
            gerhanaKontak: chunks[ci],
            gerhanaSlideIndex: ci + 1,
            gerhanaTotalSlide: totalSlide,
          ));
        }

        // ── Slide statistik TERSENDIRI — hanya Magnitude/Obskurasi/ ──
        // Durasi, TANPA daftar kontak, supaya tidak numpuk dan tidak
        // pernah butuh scroll.
        if (hasStats) {
          items.add(_InfoItem(
            type: _InfoType.gerhanaDetail,
            judul: label,
            color: const Color(0xFFCE93D8),
            icon: Icons.brightness_3,
            gerhanaKontak: const [],
            gerhanaMagnitude: data.gerhanaMagnitude,
            gerhanaObscuration: data.gerhanaObscuration,
            gerhanaDurasiGerhana: data.gerhanaDurasiGerhana,
            gerhanaDurasiTotalitas: data.gerhanaDurasiTotalitas,
            gerhanaSlideIndex: chunks.length + 1,
            gerhanaTotalSlide: totalSlide,
          ));
        }
      }
    }

    // Info Islam
    if (data != null) {
      final tglH = data.tanggalHijri;
      final blnH = data.bulanHijri;
      final thnH = data.tahunHijri;
      const blnNama = [
        'al-Muharram',
        'Safar',
        'Rabiul Awal',
        'Rabiul Akhir',
        'Jumadal Ula',
        'Jumadal Akhirah',
        'Rajab',
        'Syaban',
        'Ramadhan',
        'Syawal',
        'Zulqadah',
        'Zulhijjah',
      ];
      final bNama = blnH >= 1 && blnH <= 12 ? blnNama[blnH - 1] : '-';
      if (data.isRamadhan) {
        items.add(_InfoItem(
            type: _InfoType.infoIslam,
            judul: 'Bulan Ramadhan',
            desc: 'Hari ke-$tglH — Ramadhan $thnH H',
            color: const Color(0xFF81C784),
            icon: Icons.mosque_outlined));
      }
      if (data.isAyyamulBidh) {
        items.add(_InfoItem(
            type: _InfoType.infoIslam,
            judul: 'Ayyamul Bidh',
            desc: '$tglH $bNama $thnH H\nHari putih — saum sunnah',
            color: const Color(0xFFFFF176),
            icon: Icons.light_mode_outlined));
      }
      if (data.isTasuaAsyura) {
        items.add(_InfoItem(
            type: _InfoType.infoIslam,
            judul: tglH == 9 ? "Saum Tasu'a" : 'Saum Asyura',
            desc: '$tglH Muharram $thnH H',
            color: const Color(0xFF4FC3F7),
            icon: Icons.water_drop_outlined));
      }
      if (data.isHariTasyrik) {
        items.add(_InfoItem(
            type: _InfoType.infoIslam,
            judul: 'Hari Tasyrik',
            desc: '$tglH Zulhijjah $thnH H\nHari makan & minum',
            color: const Color(0xFFFF8A65),
            icon: Icons.celebration_outlined));
      }
    }

    if (cfg.showRealtimeSunMoon) {
      items.add(_InfoItem(
        type: _InfoType.matahari,
        judul: 'Posisi Matahari',
        color: const Color(0xFFFFA726),
        icon: Icons.wb_sunny_outlined,
        sunAz: _sunAz,
        sunAlt: _sunAlt,
        sunGeoRA: _sunGeoRA,
        sunGeoDec: _sunGeoDec,
        sunGeoGHA: _sunGeoGHA,
        sunGeoLHA: _sunGeoLHA,
        sunTopoRA: _sunTopoRA,
        sunTopoDec: _sunTopoDec,
        sunTopoGHA: _sunTopoGHA,
        sunTopoLHA: _sunTopoLHA,
        sunTopoSD: _sunTopoSD,
        sunEoT: _sunEoT,
      ));
      items.add(_InfoItem(
        type: _InfoType.bulan,
        judul: 'Posisi Bulan',
        color: const Color(0xFF90CAF9),
        icon: Icons.nightlight_outlined,
        moonAz: _moonAz,
        moonAlt: _moonAlt,
        moonElong: _moonElong,
        moonGeoRA: _moonGeoRA,
        moonGeoDec: _moonGeoDec,
        moonGeoGHA: _moonGeoGHA,
        moonGeoLHA: _moonGeoLHA,
        moonGeoHP: _moonGeoHP,
        moonGeoSD: _moonGeoSD,
        moonGeoPhase: _moonGeoPhase,
        moonGeoIllum: _moonGeoIllum,
        moonTopoRA: _moonTopoRA,
        moonTopoDec: _moonTopoDec,
        moonTopoGHA: _moonTopoGHA,
        moonTopoLHA: _moonTopoLHA,
        moonTopoSD: _moonTopoSD,
        moonTopoPhase: _moonTopoPhase,
        moonTopoIllum: _moonTopoIllum,
      ));
      items.add(_InfoItem(
        type: _InfoType.bulanRTS,
        judul: 'Terbit & Terbenam Bulan',
        color: const Color(0xFF90CAF9),
        icon: Icons.nightlight_outlined,
        moonRise: _moonRise,
        moonTransit: _moonTransit,
        moonSet: _moonSet,
      ));
    }

    if (cfg.showBayanganKiblat) {
      items.add(_InfoItem(
        type: _InfoType.bayanganKiblat,
        judul: 'Arah Kiblat & Bayangan Kiblat',
        color: DisplayThemeModeExt.gold,
        icon: Icons.explore,
        bayang1: data?.bayang1,
        bayang2: data?.bayang2,
        kiblatAz: data?.kiblatAz,
      ));
    }

    if (items.isEmpty) {
      items.add(_InfoItem(
          type: _InfoType.infoIslam,
          judul: 'PERSIS TIMES',
          desc: 'Hisab Hakiki\nDHR PP Persatuan Islam',
          color: DisplayThemeModeExt.gold,
          icon: Icons.mosque_outlined));
    }

    if (_itemIndex >= items.length) _itemIndex = 0;
    setState(() => _items = items);
  }

  // ── Format helpers ─────────────────────────────────────────────
  static const _blnM = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  static const _hariM = [
    'Ahad',
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
  ];

  String _fmtDate(DateTime dt) =>
      '${_hariM[dt.weekday % 7]}, ${dt.day} ${_blnM[dt.month - 1]} ${dt.year}';

  String _fmtDatetime(DateTime dt) {
    final jamDes = dt.hour + dt.minute / 60.0 + dt.second / 3600.0;
    return '${_fmtDate(dt)}  •  '
        '${_mf.dhhms(jamDes, optResult: 'HH:MM:SS', secDecPlaces: 0, posNegSign: '')}';
  }

  String _fmtDatetime2(DateTime dt) {
    final jamDes = dt.hour + dt.minute / 60.0 + dt.second / 3600.0;
    return '${_fmtDate(dt)}  •  '
        '${_mf.dhhm(jamDes, optResult: 'HH:MM', minDecPlaces: 0, posNegSign: '')}';
  }

  final Map<String, String> _hijriCache = {};

  String _hijriLengkap(DateTime dt, {String? kalenderKey}) {
    final kKey = kalenderKey ?? _lastKalenderKey ?? 'mabims';
    final key = '${dt.year}-${dt.month}-${dt.day}|$kKey';
    final cached = _hijriCache[key];
    if (cached != null) return cached;
    final result = _hitungHijriLengkap(dt, kalenderKey: kKey);
    _hijriCache[key] = result;
    return result;
  }

  String _tahunHijriDari(DateTime dt, {String? kalenderKey}) {
    final hijri =
        _hijriLengkap(dt, kalenderKey: kalenderKey ?? _lastKalenderKey);
    final clean = hijri.replaceAll(' H', '').trim();
    return clean.split(' ').last;
  }

  String _hitungHijriLengkap(DateTime dt, {String kalenderKey = 'mabims'}) {
    try {
      final cs = CalendarService();
      final raw = kalenderKey == 'turki'
          ? cs.serviceKalenderHijriahTURKI(dt.day, dt.month, dt.year)
          : cs.serviceKalenderHijriahMABIMS(dt.day, dt.month, dt.year);
      final parts = raw.split('|');
      final hijri = (parts.length > 1 ? parts[1] : raw)
          .trim()
          .replaceAll(' H', '')
          .trim();
      final tokens = hijri.split(' ');
      if (tokens.length >= 3) {
        final tgl = tokens[0];
        final thn = tokens[tokens.length - 1];
        final bulanRaw =
            tokens.sublist(1, tokens.length - 1).join(' ').toLowerCase();
        String bulanNama = '-';
        const map = {
          'al-muharram': 'al-Muharram',
          'muharram': 'al-Muharram',
          'safar': 'Safar',
          'shafar': 'Safar',
          'rabiul awal': 'Rabiul Awal',
          'rabiul akhir': 'Rabiul Akhir',
          'jumadal': 'Jumadal',
          'rajab': 'Rajab',
          'syaban': 'Syaban',
          'ramadhan': 'Ramadhan',
          'syawal': 'Syawal',
          'syawwal': 'Syawal',
          'zulqadah': 'Zulqadah',
          'zulhijjah': 'Zulhijjah',
        };
        for (final e in map.entries) {
          if (bulanRaw.contains(e.key)) {
            bulanNama = e.value;
            break;
          }
        }
        return '$tgl $bulanNama $thn H';
      }
      return hijri;
    } catch (_) {
      return _tahunHijriDari(dt);
    }
  }

  final _mf = MathFunction();

  String _fmtDeg(double? v) {
    if (v == null) return '-';
    return _mf.dddms(v, optResult: 'DDDMMSS', sdp: 0, posNegSign: '+/-');
  }

  String _fmtJam(double? v) {
    if (v == null || v <= 0) return '-';
    return _mf.dhhms(v, optResult: 'HH:MM:SS', secDecPlaces: 0, posNegSign: '');
  }

  String _fmtEoT(double? v) {
    if (v == null) return '-';
    return _mf.dhhms(v, optResult: 'MMSS', secDecPlaces: 0, posNegSign: '+/-');
  }

  /// Format durasi jam desimal → HH:MM:SS (untuk "Durasi Gerhana").
  String _fmtDurasiJam(double? v) {
    if (v == null || v <= 0) return '-';
    return _mf.dhhms(v, optResult: 'HHMMSS', secDecPlaces: 0, posNegSign: '');
  }

  /// Format durasi jam desimal → MM:SS (untuk "Durasi Totalitas").
  String _fmtDurasiMenit(double? v) {
    if (v == null || v <= 0) return '-';
    return _mf.dhhms(v, optResult: 'MMSS', secDecPlaces: 0, posNegSign: '');
  }

  // ── Build ──────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final gold = DisplayThemeModeExt.gold;
    final th = widget.config.theme;
    return _buildCarousel(gold, th);
  }

  Widget _buildCarousel(Color gold, DisplayThemeMode th) {
    if (_isLoading && _items.isEmpty) {
      return Center(
          child: CircularProgressIndicator(color: gold, strokeWidth: 2));
    }
    if (_items.isEmpty) return const SizedBox.shrink();

    final item = _items[_itemIndex];
    final progress = _itemSeconds / widget.config.slideDurationSeconds;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          children: List.generate(_items.length, (i) {
            final active = i == _itemIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: active ? 14 : 5,
              height: 5,
              decoration: BoxDecoration(
                color: active ? gold : Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ),
      Expanded(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
            child: _buildItem(item, th, gold),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(1),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: gold.withValues(alpha: 0.12),
            valueColor:
                AlwaysStoppedAnimation<Color>(gold.withValues(alpha: 0.8)),
            minHeight: 1.5,
          ),
        ),
      ),
    ]);
  }

  // ── Item builders ──────────────────────────────────────────────
  Widget _buildItem(_InfoItem item, DisplayThemeMode th, Color gold) {
    return switch (item.type) {
      _InfoType.countdown => _buildCountdownItem(item),
      _InfoType.matahari => _buildMatahariItem(item),
      _InfoType.bulan => _buildBulanItem(item),
      _InfoType.bulanRTS => _buildBulanRTSItem(item),
      _InfoType.infoIslam => _buildInfoIslamItem(item),
      _InfoType.bayanganKiblat => _buildBayanganItem(item, gold),
      _InfoType.gerhanaDetail => _buildGerhanaDetailItem(item), // ← BARU
    };
  }

  // ── Countdown ─────────────────────────────────────────────────
  Widget _buildCountdownItem(_InfoItem item) {
    final now = DateTime.now();
    final diff =
        item.target != null ? item.target!.difference(now) : Duration.zero;
    final d = diff.isNegative ? Duration.zero : diff;
    final days = d.inDays;
    final hrs = d.inHours % 24;
    final mins = d.inMinutes % 60;
    final secs = d.inSeconds % 60;

    return _ItemCard(
      terang: widget.config.theme.isLight,
      color: item.color,
      expand: true,
      fit: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(item.judul,
              style: TextStyle(
                fontFamily: Iluminasi.serif,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.15,
                color: item.color,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          if (item.tanggalH != null && item.tanggalH!.isNotEmpty)
            Text(item.tanggalH!,
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.55)),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          if (item.tanggalM != null)
            Text(item.tanggalM!,
                style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          if (item.catatan != null) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Colors.amber, size: 10),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(item.catatan!,
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9,
                          color: Colors.amber.shade200,
                          height: 1.25),
                      textAlign: TextAlign.center,
                      maxLines: 2),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          GoldRule(color: item.color.withValues(alpha: 0.6), starSize: 7),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
                child: _CDBox(
                    value: days.toString(), label: 'Hari', color: item.color)),
            const SizedBox(width: 4),
            Expanded(
                child: _CDBox(
                    value: hrs.toString().padLeft(2, '0'),
                    label: 'Jam',
                    color: item.color)),
            const SizedBox(width: 4),
            Expanded(
                child: _CDBox(
                    value: mins.toString().padLeft(2, '0'),
                    label: 'Mnt',
                    color: item.color)),
            const SizedBox(width: 4),
            Expanded(
                child: _CDBox(
                    value: secs.toString().padLeft(2, '0'),
                    label: 'Det',
                    color: item.color,
                    highlight: true)),
          ]),
        ],
      ),
    );
  }

  // ── Matahari ──────────────────────────────────────────────────
  Widget _buildMatahariItem(_InfoItem item) {
    return _ItemCard(
      terang: widget.config.theme.isLight,
      color: item.color,
      expand: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CelHeader(icon: item.icon, label: 'Matahari', color: item.color),
          const SizedBox(height: 8),
          _CelRow2(
              label: 'Azimut', value: _fmtDeg(item.sunAz), color: item.color),
          const SizedBox(height: 4),
          _CelRow2(
              label: 'Altitude',
              value: _fmtDeg(item.sunAlt),
              color: item.color),
          const SizedBox(height: 4),
          _CelRow2(
              label: 'Asensiorekta',
              value: _fmtDeg(item.sunTopoRA),
              color: item.color),
          const SizedBox(height: 4),
          _CelRow2(
              label: 'Deklinasi',
              value: _fmtDeg(item.sunTopoDec),
              color: item.color),
          const SizedBox(height: 4),
          _CelRow2(
              label: 'Semidiameter',
              value: _fmtDeg(item.sunTopoSD),
              color: item.color),
          const SizedBox(height: 4),
          _CelRow2(
              label: 'Equation of Time',
              value: _fmtEoT(item.sunEoT),
              color: item.color),
        ],
      ),
    );
  }

  // ── Bulan ─────────────────────────────────────────────────────
  Widget _buildBulanItem(_InfoItem item) {
    final illum = item.moonTopoIllum;
    final illumStr =
        illum != null ? '${(illum * 100).toStringAsFixed(1)}%' : '-';
    return _ItemCard(
      terang: widget.config.theme.isLight,
      color: item.color,
      expand: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CelHeader(icon: item.icon, label: 'Bulan', color: item.color),
          const SizedBox(height: 8),
          _CelRow2(
              label: 'Azimut', value: _fmtDeg(item.moonAz), color: item.color),
          const SizedBox(height: 4),
          _CelRow2(
              label: 'Altitude',
              value: _fmtDeg(item.moonAlt),
              color: item.color),
          const SizedBox(height: 4),
          _CelRow2(
              label: 'Asensiorekta',
              value: _fmtDeg(item.moonTopoRA),
              color: item.color),
          const SizedBox(height: 4),
          _CelRow2(
              label: 'Deklinasi',
              value: _fmtDeg(item.moonTopoDec),
              color: item.color),
          const SizedBox(height: 4),
          _CelRow2(
              label: 'Elongasi',
              value: _fmtDeg(item.moonElong),
              color: item.color),
          const SizedBox(height: 4),
          _CelRow2(label: 'Iluminasi', value: illumStr, color: item.color),
        ],
      ),
    );
  }

  // ── Bulan RTS ─────────────────────────────────────────────────
  Widget _buildBulanRTSItem(_InfoItem item) {
    final moonColor = const Color(0xFF90CAF9);
    Widget rtsRow(IconData icon, String label, String? value) {
      final noData = value == null || value.isEmpty;
      return Row(children: [
        Icon(icon, color: noData ? Colors.white24 : moonColor, size: 14),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label,
              style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.55))),
        ),
        Text(noData ? '-' : value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: noData ? Colors.white24 : Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            )),
      ]);
    }

    return _ItemCard(
      terang: widget.config.theme.isLight,
      color: moonColor,
      expand: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CelHeader(
              icon: Icons.nightlight_outlined,
              label: 'Terbit · Transit · Terbenam',
              color: moonColor),
          const SizedBox(height: 14),
          rtsRow(Icons.arrow_upward_rounded, 'Terbit Bulan', item.moonRise),
          const SizedBox(height: 12),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          const SizedBox(height: 12),
          rtsRow(Icons.radio_button_checked_outlined, 'Transit Bulan',
              item.moonTransit),
          const SizedBox(height: 12),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          const SizedBox(height: 12),
          rtsRow(Icons.arrow_downward_rounded, 'Terbenam Bulan', item.moonSet),
        ],
      ),
    );
  }

  // ── Info Islam ─────────────────────────────────────────────────
  Widget _buildInfoIslamItem(_InfoItem item) {
    return _ItemCard(
      terang: widget.config.theme.isLight,
      color: item.color,
      expand: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(item.icon, color: item.color, size: 32),
          const SizedBox(height: 8),
          Text(item.judul,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: item.color,
              ),
              textAlign: TextAlign.center),
          if (item.desc != null) ...[
            const SizedBox(height: 6),
            Text(item.desc!,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.7),
                  height: 1.4,
                ),
                textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }

  // ── Kiblat & Bayangan ──────────────────────────────────────────
  Widget _buildBayanganItem(_InfoItem item, Color gold) {
    final b1 = _fmtJam(item.bayang1);
    final b2 = _fmtJam(item.bayang2);
    final az = item.kiblatAz;

    return _ItemCard(
      terang: widget.config.theme.isLight,
      color: gold,
      expand: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.explore, color: gold, size: 14),
            const SizedBox(width: 6),
            Text('Arah Kiblat & Bayangan Kiblat',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: gold,
                )),
          ]),
          const SizedBox(height: 10),
          if (az != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: gold.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: gold.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                Icon(Icons.navigation,
                    color: gold.withValues(alpha: 0.85), size: 12),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Arah Kiblat',
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          color: Colors.white.withValues(alpha: 0.55))),
                ),
                Text(_fmtDeg(az),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: gold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    )),
              ]),
            ),
            const SizedBox(height: 8),
          ],
          Row(children: [
            Expanded(
                child: _BayanganMini(label: 'Bayangan 1', jam: b1, gold: gold)),
            const SizedBox(width: 8),
            Expanded(
                child: _BayanganMini(label: 'Bayangan 2', jam: b2, gold: gold)),
          ]),
        ],
      ),
    );
  }

  // ── Rincian Kontak Gerhana ─────────────────────────────────────

  Widget _buildGerhanaDetailItem(_InfoItem item) {
    const purple = Color(0xFFCE93D8);
    final kontak = item.gerhanaKontak;
    final mag = item.gerhanaMagnitude;
    final multiSlide = item.gerhanaTotalSlide > 1;

    String fmtWaktu(DateTime? dt) {
      if (dt == null) return '-';
      final jamDes = dt.hour + dt.minute / 60.0 + dt.second / 3600.0;
      return _mf.dhhms(jamDes,
          optResult: 'HH:MM:SS', secDecPlaces: 0, posNegSign: '');
    }

    String labelPendek(String raw) {
      final idx = raw.indexOf('(');
      return (idx > 0 ? raw.substring(0, idx) : raw).trim();
    }

    String kodeKontak(String raw) {
      final match = RegExp(r'\(([^)]+)\)').firstMatch(raw);
      return match != null ? match.group(1)! : '';
    }

    return _ItemCard(
      terang: widget.config.theme.isLight,
      color: purple,
      expand: true,
      child: Stack(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header — kembali ke gaya awal: judul TETAP ──
              // ("Waktu Kontak" / "Statistik Gerhana"), TANPA angka
              // slide. Nomor urut slide dipindah ke pojok kanan
              // bawah (lihat Positioned di akhir Stack).
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.brightness_3, color: purple, size: 13),
                      const SizedBox(width: 6),
                      Text(
                        kontak.isEmpty ? 'Statistik Gerhana' : 'Waktu Kontak',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.judul,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: purple,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),

              const SizedBox(height: 8),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.1)),
              const SizedBox(height: 8),

              // ── Daftar fase ──────────────────────────────────
              ...kontak.map((k) {
                final altStr = k.altDeg != null
                    ? '${k.altDeg! >= 0 ? '+' : ''}${k.altDeg!.toStringAsFixed(1)}°'
                    : '';
                final altColor = k.visible
                    ? const Color(0xFF81C784)
                    : const Color(0xFFEF9A9A);
                final kode = kodeKontak(k.label);
                final nama = labelPendek(k.label);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    if (kode.isNotEmpty)
                      SizedBox(
                        width: 24,
                        child: Text(kode,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: purple,
                            )),
                      ),
                    Expanded(
                      child: Text(nama,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.55),
                          )),
                    ),
                    if (altStr.isNotEmpty) ...[
                      Text(altStr,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: altColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          )),
                      const SizedBox(width: 8),
                    ],
                    Text(fmtWaktu(k.waktu),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontFeatures: [FontFeature.tabularFigures()],
                        )),
                  ]),
                );
              }),

              // ── Statistik: Magnitude, Obskurasi, Durasi ────────
              if (mag != null ||
                  item.gerhanaObscuration != null ||
                  item.gerhanaDurasiGerhana != null ||
                  item.gerhanaDurasiTotalitas != null) ...[
                const SizedBox(height: 4),
                Container(
                    height: 1, color: Colors.white.withValues(alpha: 0.1)),
                const SizedBox(height: 8),
                if (mag != null) ...[
                  _CelRow2(
                      label: 'Magnitude',
                      value: mag.toStringAsFixed(3),
                      color: purple),
                  const SizedBox(height: 4),
                ],
                if (item.gerhanaObscuration != null) ...[
                  _CelRow2(
                      label: 'Obskurasi',
                      value: '${item.gerhanaObscuration!.toStringAsFixed(1)}%',
                      color: purple),
                  const SizedBox(height: 4),
                ],
                if (item.gerhanaDurasiGerhana != null) ...[
                  _CelRow2(
                      label: 'Durasi Gerhana',
                      value: _fmtDurasiJam(item.gerhanaDurasiGerhana),
                      color: purple),
                  const SizedBox(height: 4),
                ],
                if (item.gerhanaDurasiTotalitas != null)
                  _CelRow2(
                      label: 'Durasi Totalitas',
                      value: _fmtDurasiMenit(item.gerhanaDurasiTotalitas),
                      color: purple),
              ],

              const SizedBox(height: 4),

              // ── Legend — hanya relevan kalau ada baris kontak ──
              if (kontak.isNotEmpty)
                Row(children: [
                  Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, color: Color(0xFF81C784))),
                  const SizedBox(width: 4),
                  Text('di atas ufuk',
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 8,
                          color: Colors.white.withValues(alpha: 0.3))),
                  const SizedBox(width: 10),
                  Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, color: Colors.red.shade300)),
                  const SizedBox(width: 4),
                  Text('di bawah ufuk',
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 8,
                          color: Colors.white.withValues(alpha: 0.3))),
                ]),
            ],
          ),

          // ── Indikator nomor slide — pojok KANAN BAWAH, hanya ──
          // muncul kalau memang ada lebih dari 1 slide (kontak +
          // statistik). Tidak lagi jadi bagian dari judul di atas.
          if (multiSlide)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: purple.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: purple.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '${item.gerhanaSlideIndex}/${item.gerhanaTotalSlide}',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: purple.withValues(alpha: 0.9),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// DATA MODEL
// ═══════════════════════════════════════════════════════════════════

enum _InfoType {
  countdown,
  matahari,
  bulan,
  bulanRTS,
  infoIslam,
  bayanganKiblat,
  gerhanaDetail,
}

class _InfoItem {
  final _InfoType type;
  final String judul;
  final String? desc, tanggalM, tanggalH, catatan;
  final DateTime? target;
  final Duration? diff;
  final Color color;
  final IconData icon;
  // Matahari
  final double? sunAz, sunAlt;
  final double? sunGeoRA, sunGeoDec, sunGeoGHA, sunGeoLHA;
  final double? sunTopoRA, sunTopoDec, sunTopoGHA, sunTopoLHA;
  final double? sunTopoSD, sunEoT;
  // Bulan
  final double? moonAz, moonAlt, moonElong;
  final double? moonGeoRA, moonGeoDec, moonGeoGHA, moonGeoLHA;
  final double? moonGeoHP, moonGeoSD, moonGeoPhase, moonGeoIllum;
  final double? moonTopoRA, moonTopoDec, moonTopoGHA, moonTopoLHA;
  final double? moonTopoSD, moonTopoPhase, moonTopoIllum;
  // Bulan RTS
  final String? moonRise, moonTransit, moonSet;
  // Kiblat
  final double? bayang1, bayang2, kiblatAz;

  // Gerhana detail ────────────────────────────────────────
  final List<GerhanaKontak> gerhanaKontak;
  final double? gerhanaMagnitude;
  final double? gerhanaObscuration;
  final double? gerhanaDurasiGerhana;
  final double? gerhanaDurasiTotalitas;

  final int gerhanaSlideIndex;
  final int gerhanaTotalSlide;

  const _InfoItem({
    required this.type,
    required this.judul,
    this.desc,
    this.tanggalM,
    this.tanggalH,
    this.catatan,
    this.target,
    this.diff,
    required this.color,
    required this.icon,
    this.sunAz,
    this.sunAlt,
    this.sunGeoRA,
    this.sunGeoDec,
    this.sunGeoGHA,
    this.sunGeoLHA,
    this.sunTopoRA,
    this.sunTopoDec,
    this.sunTopoGHA,
    this.sunTopoLHA,
    this.sunTopoSD,
    this.sunEoT,
    this.moonAz,
    this.moonAlt,
    this.moonElong,
    this.moonGeoRA,
    this.moonGeoDec,
    this.moonGeoGHA,
    this.moonGeoLHA,
    this.moonGeoHP,
    this.moonGeoSD,
    this.moonGeoPhase,
    this.moonGeoIllum,
    this.moonTopoRA,
    this.moonTopoDec,
    this.moonTopoGHA,
    this.moonTopoLHA,
    this.moonTopoSD,
    this.moonTopoPhase,
    this.moonTopoIllum,
    this.moonRise,
    this.moonTransit,
    this.moonSet,
    this.bayang1,
    this.bayang2,
    this.kiblatAz,
    this.gerhanaKontak = const [],
    this.gerhanaMagnitude,
    this.gerhanaObscuration,
    this.gerhanaDurasiGerhana,
    this.gerhanaDurasiTotalitas,
    this.gerhanaSlideIndex = 1,
    this.gerhanaTotalSlide = 1,
  });
}

// ═══════════════════════════════════════════════════════════════════
// CHILD WIDGETS
// ═══════════════════════════════════════════════════════════════════

class _ItemCard extends StatelessWidget {
  final Color color;
  final Widget child;
  final bool expand;

  /// true → isi diperkecil (scale down) supaya selalu muat di kartu,
  /// dipakai untuk tata letak berukuran tetap seperti hitung mundur.
  final bool fit;

  /// Tema terang → kartu zamrud pekat (kontras di atas foto cerah).
  final bool terang;

  const _ItemCard({
    required this.terang,
    required this.color,
    required this.child,
    this.expand = false,
    this.fit = false,
  });

  @override
  Widget build(BuildContext context) {
    // Bingkai iluminasi garis ganda; warna bingkai mengikuti jenis item.
    return SizedBox(
      width: double.infinity,
      height: expand ? double.infinity : null,
      child: IlluminatedFrame(
        color: color,
        radius: 8,
        fill: terang
            ? Iluminasi.kartuZamrud
            : Colors.black.withValues(alpha: 0.62),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (fit) {
              return Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(width: constraints.maxWidth, child: child),
                ),
              );
            }
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CDBox extends StatelessWidget {
  final String value, label;
  final Color color;
  final bool highlight;

  const _CDBox({
    required this.value,
    required this.label,
    required this.color,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: highlight
            ? color.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color.withValues(alpha: highlight ? 0.7 : 0.25),
          width: 1,
        ),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        FixedDigits(value,
            style: TextStyle(
              fontFamily: Iluminasi.serif,
              fontSize: 21,
              fontWeight: FontWeight.bold,
              height: 1.0,
              color: highlight ? color : Iluminasi.ivory,
            ),
            digitWidth: 0.56),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              color: Colors.white.withValues(alpha: 0.5),
            )),
      ]),
    );
  }
}

class _CelHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _CelHeader({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, color: color, size: 16),
      const SizedBox(width: 8),
      Flexible(
        child: Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: Iluminasi.serif,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: color,
            )),
      ),
    ]);
  }
}

class _CelRow2 extends StatelessWidget {
  final String label, value;
  final Color color;

  const _CelRow2({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.55),
            )),
        Text(value,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            )),
      ],
    );
  }
}

class _BayanganMini extends StatelessWidget {
  final String label, jam;
  final Color gold;

  const _BayanganMini({
    required this.label,
    required this.jam,
    required this.gold,
  });

  @override
  Widget build(BuildContext context) {
    final noData = jam == '-';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: noData
            ? Colors.white.withValues(alpha: 0.05)
            : gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: noData
              ? Colors.white.withValues(alpha: 0.1)
              : gold.withValues(alpha: 0.35),
        ),
      ),
      child: Column(children: [
        Text(label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              color: Colors.white.withValues(alpha: 0.5),
            )),
        const SizedBox(height: 4),
        Text(jam,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color:
                  noData ? Colors.white.withValues(alpha: 0.3) : Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            )),
      ]),
    );
  }
}
