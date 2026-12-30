// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/panels/rotating_panel.dart
// ═══════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:persis_times/persis_times.dart';

// ─── Input isolate ────────────────────────────────────────────────

class PanelIsolateInput {
  final int day, month, year;
  final double gLon, gLat, elev, tmZn;
  final String kalenderKey;
  final String azQiblat;

  const PanelIsolateInput({
    required this.day,
    required this.month,
    required this.year,
    required this.gLon,
    required this.gLat,
    required this.elev,
    required this.tmZn,
    required this.kalenderKey,
    this.azQiblat = 'spherical',
  });
}

// ─── Model rincian kontak gerhana ────────────────────────────────

/// Satu titik kontak gerhana (P1, U1, U2, Maks, U3, U4, P4).
/// [label]  → nama fase ("P1 - Awal Penumbra", "U1 - Awal Umbra", dst)
/// [waktu]  → DateTime lokal fase tersebut (null = tidak ada / tidak terlihat)
/// [altDeg] → altitude bulan/matahari saat fase (null = tidak tersedia)
/// [visible]→ apakah fase ini terlihat di atas horizon
class GerhanaKontak {
  final String label;
  final DateTime? waktu;
  final double? altDeg;
  final bool visible;

  const GerhanaKontak({
    required this.label,
    this.waktu,
    this.altDeg,
    this.visible = false,
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'waktu': waktu?.toIso8601String(),
        'altDeg': altDeg,
        'visible': visible,
      };

  factory GerhanaKontak.fromJson(Map<String, dynamic> j) => GerhanaKontak(
        label: j['label'] as String? ?? '',
        waktu:
            j['waktu'] != null ? DateTime.tryParse(j['waktu'] as String) : null,
        altDeg: (j['altDeg'] as num?)?.toDouble(),
        visible: j['visible'] as bool? ?? false,
      );
}

// ─── PanelStaticData ─────────────────────────────────────────────

/// Satu gerhana untuk layar Minimalis: yang TERLIHAT dari lokasi masjid
/// tampil di kotak kanan lengkap dengan kontaknya, yang TIDAK terlihat
/// cukup disebut di strip info.
class GerhanaRingkas {
  /// Mis. "Gerhana Bulan Total", "Gerhana Matahari Sebagian".
  final String label;
  final bool bulan;
  final DateTime waktu; // puncak, waktu lokal
  final bool terlihat;
  final bool penumbral;
  final List<GerhanaKontak> kontak;
  final double? magnitude;

  const GerhanaRingkas({
    required this.label,
    required this.bulan,
    required this.waktu,
    required this.terlihat,
    this.penumbral = false,
    this.kontak = const [],
    this.magnitude,
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'bulan': bulan,
        'waktu': waktu.toIso8601String(),
        'terlihat': terlihat,
        'penumbral': penumbral,
        'kontak': kontak.map((k) => k.toJson()).toList(),
        'magnitude': magnitude,
      };

  static GerhanaRingkas? fromJson(Map<String, dynamic> j) {
    final w = DateTime.tryParse(j['waktu'] as String? ?? '');
    if (w == null) return null;
    return GerhanaRingkas(
      label: j['label'] as String? ?? 'Gerhana',
      bulan: j['bulan'] as bool? ?? true,
      waktu: w,
      terlihat: j['terlihat'] as bool? ?? false,
      penumbral: j['penumbral'] as bool? ?? false,
      kontak: (j['kontak'] as List<dynamic>? ?? [])
          .map((e) => GerhanaKontak.fromJson(e as Map<String, dynamic>))
          .toList(),
      magnitude: (j['magnitude'] as num?)?.toDouble(),
    );
  }
}

class PanelStaticData {
  final DateTime? rashdulQiblat;

  /// Matahari tepat di atas antipoda Ka'bah berikutnya.
  final DateTime? antipodaKabah;

  /// Gerhana bulan & matahari berikutnya (terlihat & tidak terlihat).
  final List<GerhanaRingkas> daftarGerhana;

  final DateTime? awalRamadhan;
  final DateTime? idulFitri;
  final DateTime? idulAdha;
  final DateTime? gerhanaNext;
  final String? gerhanaLabel;

  /// Rincian waktu kontak gerhana terdekat (P1..P4 / U1..U4).
  /// Kosong jika gerhana tidak ditemukan atau data tidak tersedia.
  final List<GerhanaKontak> gerhanaKontak;

  /// Magnitude / umbral magnitude gerhana (null jika tidak ada).
  final double? gerhanaMagnitude;

  /// Persentase piringan yang tertutup (obskurasi).
  final double? gerhanaObscuration;

  /// Durasi total gerhana (jam desimal, dari kontak awal ke akhir).
  final double? gerhanaDurasiGerhana;

  /// Durasi fase totalitas/cincin (jam desimal). Null jika gerhana sebagian.
  final double? gerhanaDurasiTotalitas;

  final bool isAyyamulBidh;
  final bool isTasuaAsyura;
  final bool isHariTasyrik;
  final bool isRamadhan;
  final String infoIslamLabel;

  final int bulanHijri;
  final int tanggalHijri;
  final int tahunHijri;

  final double? bayang1;
  final double? bayang2;
  final double? kiblatAz;

  const PanelStaticData({
    this.rashdulQiblat,
    this.antipodaKabah,
    this.daftarGerhana = const [],
    this.awalRamadhan,
    this.idulFitri,
    this.idulAdha,
    this.gerhanaNext,
    this.gerhanaLabel,
    this.gerhanaKontak = const [],
    this.gerhanaMagnitude,
    this.gerhanaObscuration,
    this.gerhanaDurasiGerhana,
    this.gerhanaDurasiTotalitas,
    required this.isAyyamulBidh,
    required this.isTasuaAsyura,
    required this.isHariTasyrik,
    required this.isRamadhan,
    required this.infoIslamLabel,
    required this.bulanHijri,
    required this.tanggalHijri,
    required this.tahunHijri,
    this.bayang1,
    this.bayang2,
    this.kiblatAz,
  });

  Map<String, dynamic> toJson() => {
        'rashdulQiblat': rashdulQiblat?.toIso8601String(),
        'antipodaKabah': antipodaKabah?.toIso8601String(),
        'daftarGerhana': daftarGerhana.map((g) => g.toJson()).toList(),
        'awalRamadhan': awalRamadhan?.toIso8601String(),
        'idulFitri': idulFitri?.toIso8601String(),
        'idulAdha': idulAdha?.toIso8601String(),
        'gerhanaNext': gerhanaNext?.toIso8601String(),
        'gerhanaLabel': gerhanaLabel,
        'gerhanaKontak': gerhanaKontak.map((k) => k.toJson()).toList(),
        'gerhanaMagnitude': gerhanaMagnitude,
        'gerhanaObscuration': gerhanaObscuration,
        'gerhanaDurasiGerhana': gerhanaDurasiGerhana,
        'gerhanaDurasiTotalitas': gerhanaDurasiTotalitas,
        'isAyyamulBidh': isAyyamulBidh,
        'isTasuaAsyura': isTasuaAsyura,
        'isHariTasyrik': isHariTasyrik,
        'isRamadhan': isRamadhan,
        'infoIslamLabel': infoIslamLabel,
        'bulanHijri': bulanHijri,
        'tanggalHijri': tanggalHijri,
        'tahunHijri': tahunHijri,
        'bayang1': bayang1,
        'bayang2': bayang2,
        'kiblatAz': kiblatAz,
      };

  factory PanelStaticData.fromJson(Map<String, dynamic> j) => PanelStaticData(
        antipodaKabah: DateTime.tryParse(j['antipodaKabah'] as String? ?? ''),
        daftarGerhana: [
          for (final e in (j['daftarGerhana'] as List<dynamic>? ?? []))
            if (e is Map<String, dynamic>) GerhanaRingkas.fromJson(e),
        ].whereType<GerhanaRingkas>().toList(),
        rashdulQiblat: j['rashdulQiblat'] != null
            ? DateTime.tryParse(j['rashdulQiblat'] as String)
            : null,
        awalRamadhan: j['awalRamadhan'] != null
            ? DateTime.tryParse(j['awalRamadhan'] as String)
            : null,
        idulFitri: j['idulFitri'] != null
            ? DateTime.tryParse(j['idulFitri'] as String)
            : null,
        idulAdha: j['idulAdha'] != null
            ? DateTime.tryParse(j['idulAdha'] as String)
            : null,
        gerhanaNext: j['gerhanaNext'] != null
            ? DateTime.tryParse(j['gerhanaNext'] as String)
            : null,
        gerhanaLabel: j['gerhanaLabel'] as String?,
        gerhanaKontak: (j['gerhanaKontak'] as List<dynamic>? ?? [])
            .map((k) => GerhanaKontak.fromJson(k as Map<String, dynamic>))
            .toList(),
        gerhanaMagnitude: (j['gerhanaMagnitude'] as num?)?.toDouble(),
        gerhanaObscuration: (j['gerhanaObscuration'] as num?)?.toDouble(),
        gerhanaDurasiGerhana: (j['gerhanaDurasiGerhana'] as num?)?.toDouble(),
        gerhanaDurasiTotalitas:
            (j['gerhanaDurasiTotalitas'] as num?)?.toDouble(),
        isAyyamulBidh: j['isAyyamulBidh'] as bool? ?? false,
        isTasuaAsyura: j['isTasuaAsyura'] as bool? ?? false,
        isHariTasyrik: j['isHariTasyrik'] as bool? ?? false,
        isRamadhan: j['isRamadhan'] as bool? ?? false,
        infoIslamLabel: j['infoIslamLabel'] as String? ?? '',
        bulanHijri: j['bulanHijri'] as int? ?? 1,
        tanggalHijri: j['tanggalHijri'] as int? ?? 1,
        tahunHijri: j['tahunHijri'] as int? ?? 1447,
        bayang1: (j['bayang1'] as num?)?.toDouble(),
        bayang2: (j['bayang2'] as num?)?.toDouble(),
        kiblatAz: (j['kiblatAz'] as num?)?.toDouble(),
      );

  String toJsonString() => jsonEncode(toJson());

  factory PanelStaticData.fromJsonString(String s) =>
      PanelStaticData.fromJson(jsonDecode(s) as Map<String, dynamic>);
}

// ─── Top-level isolate function ───────────────────────────────────

PanelStaticData hitungPanelIsolate(PanelIsolateInput input) {
  final cs = CalendarService();
  final jdC = JulianDay();
  final le = LunarEclipseService();
  final se = SolarEclipseService();

  // ── Tanggal Hijriah hari ini ──────────────────────────────────────
  final raw = input.kalenderKey == 'turki'
      ? cs.serviceKalenderHijriahTURKI(input.day, input.month, input.year)
      : cs.serviceKalenderHijriahMABIMS(input.day, input.month, input.year);

  final parts = raw.split('|');
  final hijriPart =
      (parts.length > 1 ? parts[1] : raw).trim().replaceAll(' H', '').trim();
  final tokens = hijriPart.split(' ');

  int tglH = 1, blnH = 1, thnH = 1447;
  if (tokens.length >= 3) {
    tglH = int.tryParse(tokens[0]) ?? 1;
    thnH = int.tryParse(tokens[tokens.length - 1]) ?? 1447;
    const namaBulan = [
      'muharram',
      'safar',
      'rabiul',
      'rabiul',
      'jumadal',
      'jumadal',
      'rajab',
      'syaban',
      'ramadhan',
      'syawal',
      'zulqadah',
      'zulhijjah',
    ];
    final bulanStr =
        tokens.sublist(1, tokens.length - 1).join(' ').toLowerCase();
    for (int i = 0; i < namaBulan.length; i++) {
      if (bulanStr.contains(namaBulan[i])) {
        blnH = i + 1;
        break;
      }
    }
  }

  // ── Info Islam hari ini ───────────────────────────────────────────
  final isAyyamulBidh = (tglH >= 13 && tglH <= 15) && blnH != 9 && blnH != 12;
  final isTasuaAsyura = blnH == 1 && (tglH == 9 || tglH == 10);
  final isHariTasyrik = blnH == 12 && (tglH >= 11 && tglH <= 13);
  final isRamadhan = blnH == 9;

  String infoLabel = '';
  if (isRamadhan) infoLabel = 'Bulan Ramadhan';
  if (isAyyamulBidh) infoLabel = 'Ayyamul Bidh ($tglH)';
  if (isTasuaAsyura) infoLabel = tglH == 9 ? "Saum Tasu'a" : 'Saum Asyura';
  if (isHariTasyrik) infoLabel = 'Hari Tasyrik ($tglH Zulhijjah)';

  // ── Countdown: Rashdul Qiblat ─────────────────────────────────────
  DateTime? rashdulTarget;
  try {
    final qs = QiblaService();
    for (int y = input.year; y <= input.year + 1; y++) {
      final rashdulList = qs.getRashdulRange(
        tahunAwal: y,
        tahunAkhir: y,
        tmZn: input.tmZn,
      );
      for (final item in rashdulList) {
        for (final key in ['rashdul1', 'rashdul2']) {
          final r = item[key];
          if (r == null) continue;
          double? jdRashdul;
          try {
            jdRashdul = r.jd as double?;
          } catch (_) {}
          if (jdRashdul == null || jdRashdul.isNaN || jdRashdul.isInfinite) {
            continue;
          }
          final dt = jdToDateTime(jdRashdul, jdC, input.tmZn);
          if (dt != null && dt.isAfter(DateTime.now())) {
            rashdulTarget = dt;
            break;
          }
        }
        if (rashdulTarget != null) break;
      }
      if (rashdulTarget != null) break;
    }
  } catch (e) {
    debugPrint('Rashdul scan error: $e');
  }

  // ── Countdown: Antipoda Ka'bah ───────────────────────────────────
  DateTime? antipodaTarget;
  try {
    final qs = QiblaService();
    final daftar = qs.getAntipodaRange(
        tahunAwal: input.year, tahunAkhir: input.year + 1, tmZn: input.tmZn);
    final kandidat = <DateTime>[];
    for (final item in daftar) {
      for (final key in ['antipoda1', 'antipoda2']) {
        try {
          final jd = item[key]?.jd as double?;
          if (jd == null || !jd.isFinite) continue;
          final dt = jdToDateTime(jd, jdC, input.tmZn);
          if (dt != null && dt.isAfter(DateTime.now())) kandidat.add(dt);
        } catch (_) {}
      }
    }
    kandidat.sort();
    if (kandidat.isNotEmpty) antipodaTarget = kandidat.first;
  } catch (e) {
    debugPrint('Antipoda scan error: $e');
  }

  // ── Countdown: Ramadhan, Idul Fitri, Idul Adha ───────────────────
  DateTime? awalRamadhan, idulFitri, idulAdha;

  double abq(int bulan, int thn) {
    return input.kalenderKey == 'turki'
        ? cs.abqTurki(bulan, thn)
        : cs.abqMabims(bulan, thn);
  }

  for (int thn = thnH; thn <= thnH + 2; thn++) {
    if (awalRamadhan == null) {
      try {
        final jdRam = abq(9, thn);
        final dt9 = jdToDateTime(jdRam, jdC, input.tmZn);
        if (dt9 != null && dt9.isAfter(DateTime.now())) awalRamadhan = dt9;
      } catch (_) {}
    }
    if (idulFitri == null) {
      try {
        final jdFit = abq(10, thn);
        final dt10 = jdToDateTime(jdFit, jdC, input.tmZn);
        if (dt10 != null && dt10.isAfter(DateTime.now())) idulFitri = dt10;
      } catch (_) {}
    }
    if (idulAdha == null) {
      try {
        final jdAdha = abq(12, thn) + 9;
        final dt12 = jdToDateTime(jdAdha, jdC, input.tmZn);
        if (dt12 != null && dt12.isAfter(DateTime.now())) idulAdha = dt12;
      } catch (_) {}
    }
    if (awalRamadhan != null && idulFitri != null && idulAdha != null) break;
  }

  // ── Helper umum ───────────────────────────────────────────────────

  double? safeField(double? Function() fn) {
    try {
      final v = fn();
      if (v == null || v.isNaN || v.isInfinite) return null;
      return v;
    } catch (_) {
      return null;
    }
  }

  String buildGerhanaLabel(String prefix, String jenis) {
    final clean = jenis
        .replaceAll(RegExp(r'GERHANA BULAN', caseSensitive: false), '')
        .replaceAll(RegExp(r'GERHANA MATAHARI', caseSensitive: false), '')
        .trim();
    final formatted = clean.isNotEmpty
        ? clean[0].toUpperCase() + clean.substring(1).toLowerCase()
        : '';
    final isPenumbral = clean.toLowerCase().contains('penumbra');
    final label = '$prefix${formatted.isNotEmpty ? " $formatted" : ""}';
    return isPenumbral ? '$label|penumbral' : label;
  }

  bool isTerlihat(dynamic e) {
    final alts = [
      safeField(() => e.altP1 as double?),
      safeField(() => e.altU1 as double?),
      safeField(() => e.altU2 as double?),
      safeField(() => e.altMx as double?),
      safeField(() => e.altU3 as double?),
      safeField(() => e.altU4 as double?),
      safeField(() => e.altP4 as double?),
    ];
    return alts.any((a) => a != null && a > 0);
  }

  // ── Scan gerhana + ekstrak kontak ─────────────────────────────────

  DateTime? gerhanaNext;
  String? gerhanaLabel;
  List<GerhanaKontak> gerhanaKontak = [];
  double? gerhanaMagnitude;
  double? gerhanaObscuration;
  double? gerhanaDurasiGerhana;
  double? gerhanaDurasiTotalitas;

  final thnScan1 = thnH;
  final thnScan2 = thnH + 2;

  // Simpan objek gerhana terpilih agar bisa ekstrak kontaknya
  // Semua gerhana mendatang per jenis (untuk daftarGerhana).
  final semuaBulan = <(DateTime, String, bool, dynamic)>[];
  final semuaMatahari = <(DateTime, String, bool, dynamic)>[];

  dynamic bestLunarE;
  dynamic bestSolarE;
  DateTime? bestDt;
  String? bestLabel;
  bool bestIsLunar = false;

  void considerCandidate(DateTime? dt, String? label, dynamic e, bool isLunar) {
    if (dt == null || label == null) return;
    if (bestDt == null || dt.isBefore(bestDt!)) {
      bestDt = dt;
      bestLabel = label;
      if (isLunar) {
        bestLunarE = e;
        bestSolarE = null;
        bestIsLunar = true;
      } else {
        bestSolarE = e;
        bestLunarE = null;
        bestIsLunar = false;
      }
    }
  }

  try {
    // ── Gerhana Bulan Lokal ──────────────────────────────────────
    final lunarList = le.lunarEclipseLocalRangeHijri(
      tahunAwalH: thnScan1,
      tahunAkhirH: thnScan2,
      gLon: input.gLon,
      gLat: input.gLat,
      elev: input.elev,
      pres: 1010.0,
      temp: 10.0,
      tmZn: input.tmZn,
      timeScale: TimeScale.jdTD,
    );

    for (final e in lunarList) {
      final jdMx = safeField(() => e.mx);
      if (jdMx == null) continue;
      {
        final dtAll = jdToDateTime(jdMx, jdC, input.tmZn);
        if (dtAll != null && dtAll.isAfter(DateTime.now())) {
          String j = '';
          try {
            j = e.jenis as String? ?? '';
          } catch (_) {}
          semuaBulan.add(
              (dtAll, buildGerhanaLabel('Gerhana Bulan', j), isTerlihat(e), e));
        }
      }
      if (!isTerlihat(e)) continue;
      final dt2 = jdToDateTime(jdMx, jdC, input.tmZn);
      if (dt2 != null && dt2.isAfter(DateTime.now())) {
        String jenis = '';
        try {
          jenis = e.jenis as String? ?? '';
        } catch (_) {}
        considerCandidate(
            dt2, buildGerhanaLabel('Gerhana Bulan', jenis), e, true);
      }
    }

    // ── Gerhana Matahari Lokal ───────────────────────────────────
    final solarList = se.solarEclipseLocalRangeHijri(
      tahunAwalH: thnScan1,
      tahunAkhirH: thnScan2,
      gLon: input.gLon,
      gLat: input.gLat,
      elev: input.elev,
      pres: 1010.0,
      temp: 10.0,
      tmZn: input.tmZn,
      timeScale: TimeScale.jdTD,
    );

    for (final e in solarList) {
      double? jdMx = safeField(() => e.mxUT);
      jdMx ??= safeField(() => e.mxTD);
      if (jdMx == null) continue;
      {
        final dtAll = jdToDateTime(jdMx, jdC, input.tmZn);
        if (dtAll != null && dtAll.isAfter(DateTime.now())) {
          String j = '';
          try {
            j = e.jenis as String? ?? '';
          } catch (_) {}
          semuaMatahari.add((
            dtAll,
            buildGerhanaLabel('Gerhana Matahari', j),
            isTerlihat(e),
            e
          ));
        }
      }
      if (!isTerlihat(e)) continue;
      final dt2 = jdToDateTime(jdMx, jdC, input.tmZn);
      if (dt2 != null && dt2.isAfter(DateTime.now())) {
        String jenis = '';
        try {
          jenis = e.jenis as String? ?? '';
        } catch (_) {}
        considerCandidate(
            dt2, buildGerhanaLabel('Gerhana Matahari', jenis), e, false);
      }
    }

    gerhanaNext = bestDt;
    gerhanaLabel = bestLabel;

    // ── Ekstrak kontak & statistik dari gerhana terpilih ─────────
    if (bestIsLunar && bestLunarE != null) {
      final e = bestLunarE;
      gerhanaKontak = _ekstrakKontakLunar(e, jdC, input.tmZn);
      gerhanaMagnitude = safeField(() => e.magnitude as double?) ??
          safeField(() => e.umbralMagnitude as double?);
      gerhanaObscuration = safeField(() => e.obscuration as double?);
      gerhanaDurasiGerhana = safeField(() => e.durasiGerhana as double?);
      gerhanaDurasiTotalitas = safeField(() => e.durasiTotalitas as double?);
    } else if (!bestIsLunar && bestSolarE != null) {
      final e = bestSolarE;
      gerhanaKontak = _ekstrakKontakSolar(e, jdC, input.tmZn);
      gerhanaMagnitude = safeField(() => e.magnitude as double?);
      gerhanaObscuration = safeField(() => e.obscuration as double?);
      gerhanaDurasiGerhana = safeField(() => e.durasiGerhana as double?);
      gerhanaDurasiTotalitas = safeField(() => e.durasiTotalitas as double?);
    }
  } catch (e) {
    debugPrint('Gerhana scan error: $e');
  }

  // ── Ringkasan per jenis: gerhana berikutnya (terlihat atau tidak) dan,
  // bila yang berikutnya tidak terlihat, gerhana terlihat sesudahnya.
  final daftarGerhana = <GerhanaRingkas>[];
  for (final (semua, bulan) in [(semuaBulan, true), (semuaMatahari, false)]) {
    semua.sort((a, b) => a.$1.compareTo(b.$1));
    final pilih = <(DateTime, String, bool, dynamic)>[];
    if (semua.isNotEmpty) pilih.add(semua.first);
    if (semua.isNotEmpty && !semua.first.$3) {
      for (final g in semua.skip(1)) {
        if (g.$3) {
          pilih.add(g);
          break;
        }
      }
    }
    for (final (dt, rawLabel, terlihat, e) in pilih) {
      try {
        daftarGerhana.add(GerhanaRingkas(
          label: rawLabel.split('|').first.trim(),
          bulan: bulan,
          waktu: dt,
          terlihat: terlihat,
          penumbral: rawLabel.contains('|penumbral'),
          kontak: terlihat
              ? (bulan
                  ? _ekstrakKontakLunar(e, jdC, input.tmZn)
                  : _ekstrakKontakSolar(e, jdC, input.tmZn))
              : const [],
          magnitude: safeField(() => e.magnitude as double?) ??
              safeField(() => e.umbralMagnitude as double?),
        ));
      } catch (err) {
        debugPrint('Ringkas gerhana error: $err');
      }
    }
  }
  daftarGerhana.sort((a, b) => a.waktu.compareTo(b.waktu));

  // ── Kiblat & Bayangan ─────────────────────────────────────────────
  double? bayang1, bayang2, kiblatAz;
  try {
    final qs = QiblaService().getQibla(
      tglM: input.day,
      blnM: input.month,
      thnM: input.year,
      gLon: input.gLon,
      gLat: input.gLat,
      tmZn: input.tmZn,
      azQiblat: input.azQiblat,
    );
    bayang1 = qs.bayangan1;
    bayang2 = qs.bayangan2;
    kiblatAz = switch (input.azQiblat.toLowerCase()) {
      'ellipsoid' => qs.arahEllipsoid,
      'vincenty' => qs.arahVincenty,
      _ => qs.arahSpherical,
    };
  } catch (e) {
    debugPrint('Kiblat hitung error: $e');
  }

  return PanelStaticData(
    rashdulQiblat: rashdulTarget,
    antipodaKabah: antipodaTarget,
    daftarGerhana: daftarGerhana,
    awalRamadhan: awalRamadhan,
    idulFitri: idulFitri,
    idulAdha: idulAdha,
    gerhanaNext: gerhanaNext,
    gerhanaLabel: gerhanaLabel,
    gerhanaKontak: gerhanaKontak,
    gerhanaMagnitude: gerhanaMagnitude,
    gerhanaObscuration: gerhanaObscuration,
    gerhanaDurasiGerhana: gerhanaDurasiGerhana,
    gerhanaDurasiTotalitas: gerhanaDurasiTotalitas,
    isAyyamulBidh: isAyyamulBidh,
    isTasuaAsyura: isTasuaAsyura,
    isHariTasyrik: isHariTasyrik,
    isRamadhan: isRamadhan,
    infoIslamLabel: infoLabel,
    bulanHijri: blnH,
    tanggalHijri: tglH,
    tahunHijri: thnH,
    bayang1: bayang1,
    bayang2: bayang2,
    kiblatAz: kiblatAz,
  );
}

// ─── Ekstrak kontak Gerhana Bulan ────────────────────────────────

List<GerhanaKontak> _ekstrakKontakLunar(dynamic e, JulianDay jdC, double tmZn) {
  final result = <GerhanaKontak>[];

  double? safe(double? Function() fn) {
    try {
      final v = fn();
      if (v == null || v.isNaN || v.isInfinite) return null;
      return v;
    } catch (_) {
      return null;
    }
  }

  // Titik kontak Gerhana Bulan: P1 U1 U2 Maks U3 U4 P4
  // P = Penumbra, U = Umbra
  final kontak = [
    (
      'Awal Penumbra (P1)',
      safe(() => e.p1 as double?),
      safe(() => e.altP1 as double?)
    ),
    (
      'Awal Umbra (U1)',
      safe(() => e.u1 as double?),
      safe(() => e.altU1 as double?)
    ),
    (
      'Awal Total (U2)',
      safe(() => e.u2 as double?),
      safe(() => e.altU2 as double?)
    ),
    (
      'Puncak (Mx)',
      safe(() => e.mx as double?),
      safe(() => e.altMx as double?)
    ),
    (
      'Akhir Total (U3)',
      safe(() => e.u3 as double?),
      safe(() => e.altU3 as double?)
    ),
    (
      'Akhir Umbra (U4)',
      safe(() => e.u4 as double?),
      safe(() => e.altU4 as double?)
    ),
    (
      'Akhir Penumbra (P4)',
      safe(() => e.p4 as double?),
      safe(() => e.altP4 as double?)
    ),
  ];

  for (final (label, jd, alt) in kontak) {
    if (jd == null) {
      continue; // fase tidak ada (misal gerhana sebagian: tidak ada U2/U3)
    }
    final dt = jdToDateTime(jd, jdC, tmZn);
    result.add(GerhanaKontak(
      label: label,
      waktu: dt,
      altDeg: alt,
      visible: alt != null && alt > 0,
    ));
  }
  return result;
}

// ─── Ekstrak kontak Gerhana Matahari ─────────────────────────────

/// Menggunakan skala waktu UT saja (tidak ada toggle UT/TD di panel display).
List<GerhanaKontak> _ekstrakKontakSolar(dynamic e, JulianDay jdC, double tmZn) {
  final result = <GerhanaKontak>[];

  double? safe(double? Function() fn) {
    try {
      final v = fn();
      if (v == null || v.isNaN || v.isInfinite) return null;
      return v;
    } catch (_) {
      return null;
    }
  }

  // Titik kontak Gerhana Matahari: U1 U2 Mx U3 U4 (semua dari field *UT)
  // U2/U3 hanya ada pada gerhana Total/Cincin (null pada Sebagian → di-skip otomatis)
  final kontak = [
    ('Awal Sebagian (U1)', safe(() => e.u1UT), safe(() => e.altU1 as double?)),
    (
      'Awal Total/Cincin (U2)',
      safe(() => e.u2UT),
      safe(() => e.altU2 as double?)
    ),
    ('Puncak (Mx)', safe(() => e.mxUT), safe(() => e.altMx as double?)),
    (
      'Akhir Total/Cincin (U3)',
      safe(() => e.u3UT),
      safe(() => e.altU3 as double?)
    ),
    ('Akhir Sebagian (U4)', safe(() => e.u4UT), safe(() => e.altU4 as double?)),
  ];

  for (final (label, jd, alt) in kontak) {
    if (jd == null) continue;
    final dt = jdToDateTime(jd, jdC, tmZn);
    result.add(GerhanaKontak(
      label: label,
      waktu: dt,
      altDeg: alt,
      visible: alt != null && alt > 0,
    ));
  }
  return result;
}

// ─── Helper: JD → DateTime lokal ─────────────────────────────────

DateTime? jdToDateTime(double jd, JulianDay jdC, double tmZn) {
  try {
    final tgl = int.tryParse(jdC.jdkm(jd, tmZn, 'TGL').trim()) ?? 0;
    final bln = int.tryParse(jdC.jdkm(jd, tmZn, 'BLN').trim()) ?? 0;
    final thn = int.tryParse(jdC.jdkm(jd, tmZn, 'THN').trim()) ?? 0;

    // thn < 1 menangkap tahun negatif (BCE) dan tahun 0
    if (tgl == 0 || bln == 0 || thn < 1) return null;

    final jamDes = double.tryParse(jdC.jdkm(jd, tmZn, 'JAMDES').trim()) ?? 0;

    final hmsStr = MathFunction().dhhms(
      jamDes,
      optResult: 'HH:MM:SS',
      secDecPlaces: 0,
      posNegSign: '',
    );

    final parts = hmsStr.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final s = int.tryParse(parts[2]) ?? 0;

    return DateTime(thn, bln, tgl, h, m, s);
  } catch (_) {
    return null;
  }
}
