// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/models/strip_info.dart
//
// Isi strip info layar Minimalis: satu baris per info, bergiliran.
// Urutan mengikuti issue #68 — bayangan & arah kiblat, Rashdul Qiblat,
// antipoda Ka'bah, hari besar, gerhana yang TIDAK terlihat (yang terlihat
// tampil di kotak kanan), lalu Bulan & Matahari.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../panels/rotating_panel.dart';
import '../services/falak_realtime.dart';
import 'display_config.dart';

class StripItem {
  final String judul;

  /// Potongan keterangan; ikon opsional di depan tiap potongan.
  final List<(IconData?, String)> isi;

  /// Bila ada: hitung mundur "… lagi" di ujung kanan.
  final DateTime? target;

  const StripItem(this.judul, this.isi, {this.target});
}

const _hari = ['Ahad', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', //
  'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String _dua(int n) => n.toString().padLeft(2, '0');

/// "WIB" / "WITA" / "WIT", selain itu "UTC+x".
String labelZona(double tz) => switch (tz) {
      7 => 'WIB',
      8 => 'WITA',
      9 => 'WIT',
      _ => 'UTC${tz >= 0 ? '+' : ''}${tz % 1 == 0 ? tz.toInt() : tz}',
    };

String tanggalPanjang(DateTime d) =>
    '${_hari[d.weekday % 7]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';

String jamMenit(DateTime d) => '${_dua(d.hour)}:${_dua(d.minute)}';

/// Jam desimal (mis. 8.74) → "08:44". Null bila tidak valid.
String? jamDesimal(double? v) {
  if (v == null || !v.isFinite || v <= 0 || v >= 24) return null;
  final total = (v * 60).round();
  return '${_dua(total ~/ 60 % 24)}:${_dua(total % 60)}';
}

/// Derajat → "295° 10′ 08″".
String derajatDms(double v) {
  final neg = v < 0;
  var totalDetik = (v.abs() * 3600).round();
  final d = totalDetik ~/ 3600;
  totalDetik %= 3600;
  return '${neg ? '−' : ''}$d° ${_dua(totalDetik ~/ 60)}′ ${_dua(totalDetik % 60)}″';
}

/// Derajat desimal satu angka di belakang koma: "180,5°".
String derajatDesimal(double? v) {
  if (v == null || !v.isFinite) return '–';
  final s = v.abs().toStringAsFixed(1).replaceAll('.', ',');
  return '${v < 0 ? '−' : ''}$s°';
}

/// Asensiorekta (derajat) → jam: "18j 40m".
String asensiorekta(double? derajat) {
  if (derajat == null || !derajat.isFinite) return '–';
  final menit = ((derajat % 360) / 15 * 60).round();
  return '${menit ~/ 60 % 24}j ${_dua(menit % 60)}m';
}

/// "149 hari 05 jam 29 mnt 11 dtk lagi".
String sisaPanjang(Duration d) {
  if (d.isNegative) return 'sedang berlangsung';
  final h = d.inDays;
  final j = _dua(d.inHours % 24);
  final m = _dua(d.inMinutes % 60);
  final s = _dua(d.inSeconds % 60);
  return h > 0
      ? '$h hari $j jam $m mnt $s dtk lagi'
      : '$j jam $m mnt $s dtk lagi';
}

/// Jam "HH:MM" dari jadwal salat hari ini → DateTime.
DateTime? _jamJadwal(
    List<Map<String, dynamic>> waktuSalat, String nama, DateTime now) {
  for (final w in waktuSalat) {
    if (w['nama'] != nama) continue;
    final p = (w['jam'] as String).split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return DateTime(now.year, now.month, now.day, h, m);
  }
  return null;
}

List<StripItem> susunStripInfo({
  required DisplayConfig config,
  required DateTime now,
  required double tz,
  required List<Map<String, dynamic>> waktuSalat,
  PanelStaticData? harian,
  RealtimeResult? posisi,
}) {
  final z = labelZona(tz);
  final items = <StripItem>[];
  final d = harian;

  String waktuLengkap(DateTime t) => '${tanggalPanjang(t)}, ${jamMenit(t)} $z';

  // ── Kiblat ──────────────────────────────────────────────────────
  if (config.showBayanganKiblat && d != null) {
    // Bayangan hanya ada saat Matahari di atas ufuk: jam di luar
    // Syuruk–Magrib (mis. Matahari tidak pernah di azimut kiblat pada
    // bulan itu) tidak ditampilkan.
    final terbit = _jamJadwal(waktuSalat, 'Syuruk', now);
    final terbenam = _jamJadwal(waktuSalat, 'Magrib', now);
    bool siang(double? v) {
      final j = jamDesimal(v);
      if (j == null) return false;
      if (terbit == null || terbenam == null) return true;
      final t = DateTime(now.year, now.month, now.day, 0, 0)
          .add(Duration(minutes: (v! * 60).round()));
      return t.isAfter(terbit) && t.isBefore(terbenam);
    }

    final isi = <(IconData?, String)>[
      if (siang(d.bayang1)) (Icons.arrow_upward, '${jamDesimal(d.bayang1)} $z'),
      if (siang(d.bayang2))
        (Icons.arrow_downward, '${jamDesimal(d.bayang2)} $z'),
    ];
    if (isi.isNotEmpty) items.add(StripItem('Bayangan Kiblat hari ini', isi));
    if (d.kiblatAz != null && d.kiblatAz!.isFinite) {
      items.add(StripItem('Arah Kiblat ${config.namaMasjid}',
          [(Icons.explore_outlined, derajatDms(d.kiblatAz!))]));
    }
  }

  if (d != null) {
    if (config.showRashdulQiblat && d.rashdulQiblat != null) {
      items.add(StripItem(
          'Rashdul Qiblat', [(null, waktuLengkap(d.rashdulQiblat!))],
          target: d.rashdulQiblat));
    }
    if (config.showRashdulQiblat && d.antipodaKabah != null) {
      items.add(StripItem(
          "Antipoda Ka'bah", [(null, waktuLengkap(d.antipodaKabah!))],
          target: d.antipodaKabah));
    }

    // ── Hari besar ──────────────────────────────────────────────
    final bln = d.bulanHijri, tgl = d.tanggalHijri, thn = d.tahunHijri;
    void hariBesar(String nama, DateTime? t, bool tahunDepan) {
      if (t == null) return;
      items.add(StripItem(
          '$nama ${tahunDepan ? thn + 1 : thn} H', [(null, tanggalPanjang(t))],
          target: t));
    }

    hariBesar('Awal Ramadhan', d.awalRamadhan, bln >= 9);
    hariBesar('Idul Fitri', d.idulFitri, bln >= 10);
    hariBesar('Idul Adha', d.idulAdha, bln == 12 && tgl >= 10);

    if (d.isRamadhan) {
      items.add(StripItem('Ramadhan $thn H', [(null, 'Hari ke-$tgl')]));
    }
    if (d.isAyyamulBidh) {
      items.add(StripItem('Ayyamul Bidh', [(null, 'Hari putih, saum sunnah')]));
    }
    if (d.isTasuaAsyura) {
      items.add(StripItem(tgl == 9 ? "Saum Tasu'a" : 'Saum Asyura',
          [(null, '$tgl Muharram $thn H')]));
    }
    if (d.isHariTasyrik) {
      items.add(StripItem('Hari Tasyrik', [(null, '$tgl Zulhijjah $thn H')]));
    }

    // ── Gerhana yang tidak terlihat dari lokasi masjid ──────────
    if (config.showGerhana) {
      for (final g in d.daftarGerhana.where((g) => !g.terlihat)) {
        items.add(StripItem(g.label, [
          (null, waktuLengkap(g.waktu)),
          (Icons.visibility_off_outlined, 'tidak terlihat dari lokasi ini'),
        ]));
      }
    }
  }

  // ── Bulan & Matahari ───────────────────────────────────────────
  final p = posisi;
  if (config.showRealtimeSunMoon && p != null) {
    String rts(String? v) =>
        v == null ? '–' : (v.length >= 5 ? v.substring(0, 5) : v);
    items.add(StripItem('Bulan', [
      (Icons.north_east, 'Terbit ${rts(p.moonRise)}'),
      (Icons.vertical_align_top, 'Transit ${rts(p.moonTransit)}'),
      (Icons.south_east, 'Terbenam ${rts(p.moonSet)}'),
    ]));
    items.add(StripItem('Posisi Bulan', [
      (null, 'Az ${derajatDesimal(p.moonAz)}'),
      (null, 'Alt ${derajatDesimal(p.moonAlt)}'),
      (null, 'RA ${asensiorekta(p.moonTopoRA)}'),
      (null, 'Dek ${derajatDesimal(p.moonTopoDec)}'),
      (null, 'Iluminasi ${(p.moonTopoIllum * 100).toStringAsFixed(0)}%'),
    ]));
    items.add(StripItem('Posisi Matahari', [
      (null, 'Az ${derajatDesimal(p.sunAz)}'),
      (null, 'Alt ${derajatDesimal(p.sunAlt)}'),
      (null, 'RA ${asensiorekta(p.sunTopoRA)}'),
      (null, 'Dek ${derajatDesimal(p.sunTopoDec)}'),
    ]));
  }

  return items;
}
