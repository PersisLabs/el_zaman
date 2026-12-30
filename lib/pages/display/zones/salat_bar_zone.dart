
import 'package:flutter/material.dart';
import '../models/display_config.dart';
import '../widgets/ornaments.dart';

DateTime? _jamHariIni(String jam, DateTime now) {
  try {
    final p = jam.split(':');
    if (p.length != 2) return null;
    return DateTime(
        now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
  } catch (_) {
    return null;
  }
}

/// Waktu salat berikutnya di antara [items] (urut sesuai jadwal hari ini).
///
/// Item yang jamnya lebih kecil dari item sebelumnya (mis. Akhir Isya
/// 00:xx) dianggap jatuh ESOK HARI. Bila semua sudah lewat → item pertama
/// (Subuh) esok hari. `index` menunjuk posisi di [items].
({int index, String nama, Duration sisa})? cariSalatBerikutnya(
    List<Map<String, dynamic>> items, DateTime now) {
  if (items.isEmpty) return null;
  for (int i = 0; i < items.length; i++) {
    final waktu = _jamHariIni(items[i]['jam'] as String, now);
    if (waktu == null) continue;
    var lintasTengahMalam = false;
    if (i > 0) {
      final prev = _jamHariIni(items[i - 1]['jam'] as String, now);
      if (prev != null && waktu.isBefore(prev)) lintasTengahMalam = true;
    }
    final efektif =
        lintasTengahMalam ? waktu.add(const Duration(days: 1)) : waktu;
    if (efektif.isAfter(now)) {
      return (
        index: i,
        nama: items[i]['nama'] as String,
        sisa: efektif.difference(now),
      );
    }
  }
  final first = _jamHariIni(items.first['jam'] as String, now);
  if (first == null) return null;
  return (
    index: 0,
    nama: items.first['nama'] as String,
    sisa: first.add(const Duration(days: 1)).difference(now),
  );
}

/// Format sisa waktu `j:mm:ss`.
String formatSisaWaktu(Duration d) {
  final dur = d.isNegative ? Duration.zero : d;
  final m = (dur.inMinutes % 60).toString().padLeft(2, '0');
  final s = (dur.inSeconds % 60).toString().padLeft(2, '0');
  return '${dur.inHours}:$m:$s';
}

/// Waktu salat yang ditampilkan sesuai pengaturan (Syuruk, Duha, Akhir
/// Isya bisa disembunyikan).
List<Map<String, dynamic>> salatTampil(
    List<Map<String, dynamic>> waktuSalat, DisplayConfig config) {
  return waktuSalat.where((w) {
    final nama = w['nama'] as String;
    if (nama == 'Syuruk' && !config.showSyuruk) return false;
    if (nama == 'Duha' && !config.showDuha) return false;
    if (nama == 'Akhir Isya' && !config.showAkhirIsya) return false;
    return true;
  }).toList();
}

// ═══════════════════════════════════════════════════════════════════
// NEXT SALAT BADGE
// ═══════════════════════════════════════════════════════════════════

class NextSalatBadge extends StatelessWidget {
  final List<Map<String, dynamic>> waktuSalat;
  final DateTime now;
  final DisplayConfig config;
  final bool compact;

  // ── BARU: kalau diisi, warna aksen (jarum-ish text & icon) badge ──
  // ini akan PAKSA memakai warna ini, TIDAK ikut tema (config.theme.
  // activeColor). Dipakai khusus di template Sidebar & Jam Analog
  // supaya tampilannya tetap gold, terlepas dari tema apa yang dipilih
  // user di pengaturan. Default null → perilaku ASLI (ikut tema),
  // jadi Klasik & Portrait tidak terpengaruh sama sekali.
  final Color? forceAccentColor;

  const NextSalatBadge({
    super.key,
    required this.waktuSalat,
    required this.now,
    required this.config,
    this.compact = false,
    this.forceAccentColor,
  });

  ({String nama, Duration sisa})? get _nextSalat {
    final n = cariSalatBerikutnya(waktuSalat, now);
    return n == null ? null : (nama: n.nama, sisa: n.sisa);
  }

  String _fmtSisa(Duration d) => formatSisaWaktu(d);

  @override
  Widget build(BuildContext context) {
    final next = _nextSalat;
    if (next == null) return const SizedBox.shrink();

    final activeColor = forceAccentColor ?? config.theme.activeColor;
    final fs = compact ? 11.0 : 13.0;

    return IlluminatedFrame(
      radius: 22,
      corners: false,
      color: Iluminasi.gold,
      fill: Colors.black.withValues(alpha: 0.72),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 5 : 7,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          KhatamStar(size: compact ? 7 : 9, color: activeColor),
          const SizedBox(width: 8),
          Text(
            'Menjelang ',
            style: TextStyle(
              fontFamily: Iluminasi.sans,
              fontSize: fs - 1,
              color: Iluminasi.ivoryMuted,
            ),
          ),
          Text(
            next.nama,
            style: TextStyle(
              fontFamily: Iluminasi.serif,
              fontSize: fs + 3,
              fontWeight: FontWeight.w700,
              color: Iluminasi.ivory,
              height: 1.1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(width: 10),
          FixedDigits(
            _fmtSisa(next.sisa),
            style: TextStyle(
              fontFamily: Iluminasi.serif,
              fontSize: fs + 3,
              fontWeight: FontWeight.w700,
              color: activeColor,
              height: 1.1,
            ),
            digitWidth: 0.56,
            separatorWidth: 0.28,
          ),
        ],
      ),
    );
  }
}
