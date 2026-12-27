import 'package:flutter/material.dart';
import '../models/display_config.dart';

class SalatBarZone extends StatelessWidget {
  final List<Map<String, dynamic>> waktuSalat;
  final DateTime now;
  final DisplayConfig config;
  final bool compact;

  const SalatBarZone({
    super.key,
    required this.waktuSalat,
    required this.now,
    required this.config,
    this.compact = false,
  });

  DateTime? _parseJam(String jam) {
    try {
      final p = jam.split(':');
      if (p.length != 2) return null;
      return DateTime(
          now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
    } catch (_) {
      return null;
    }
  }

  /// Menghitung status aktif untuk setiap item di [waktuSalat] ASLI,
  /// identik dengan logika HeaderCard._updatePrayerState().
  ///
  /// Return: map dari index waktuSalat asli → bool aktif.
  Map<int, bool> _computeAktifMap() {
    final result = <int, bool>{};
    if (waktuSalat.isEmpty) return result;

    for (int i = 0; i < waktuSalat.length; i++) {
      final waktu = _parseJam(waktuSalat[i]['jam'] as String);
      if (waktu == null) {
        result[i] = false;
        continue;
      }

      final isLast = i == waktuSalat.length - 1;
      final nextRaw = isLast
          // Akhir Isya → Subuh: ambil item pertama sebagai batas atas
          ? _parseJam(waktuSalat.first['jam'] as String)
          : _parseJam(waktuSalat[i + 1]['jam'] as String);

      bool aktif;
      if (nextRaw == null) {
        aktif = now.isAfter(waktu);
      } else {
        // Jika nextRaw TIDAK setelah waktu pada timeline harian
        // (mis. Isya 20:01 → Akhir Isya 00:15), geser nextRaw +1 hari
        // supaya perbandingan waktu tetap valid melewati tengah malam.
        final nextJam = nextRaw.isAfter(waktu)
            ? nextRaw
            : nextRaw.add(const Duration(days: 1));
        aktif = now.isAfter(waktu) && now.isBefore(nextJam);
      }

      result[i] = aktif;
    }

    return result;
  }

  List<Map<String, dynamic>> get _filteredSalat {
    if (waktuSalat.isEmpty) return [];
    return waktuSalat.where((w) {
      final nama = w['nama'] as String;
      if (nama == 'Syuruk' && !config.showSyuruk) return false;
      if (nama == 'Duha' && !config.showDuha) return false;
      if (nama == 'Akhir Isya' && !config.showAkhirIsya) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final gold = DisplayThemeModeExt.gold;
    final th = config.theme;
    final items = _filteredSalat;
    final height = compact ? 56.0 : 68.0;

    final aktifMap = _computeAktifMap();

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        border: Border(
          top: BorderSide(color: gold.withValues(alpha: 0.3), width: 1),
        ),
      ),
      child: items.isEmpty
          ? const SizedBox.shrink()
          : Row(
              children: items.asMap().entries.map((entry) {
                final i = entry.key;
                final w = entry.value;
                final originalIndex = waktuSalat.indexOf(w);
                final aktif = aktifMap[originalIndex] ?? false;
                final nama = w['nama'] as String;
                final jam = w['jam'] as String;

                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    decoration: BoxDecoration(
                      color: aktif
                          ? th.activeColor.withValues(alpha: 0.25)
                          : Colors.transparent,
                      border: Border(
                        left: i > 0
                            ? BorderSide(
                                color: Colors.white.withValues(alpha: 0.08),
                                width: 1,
                              )
                            : BorderSide.none,
                        bottom: aktif
                            ? BorderSide(color: th.activeColor, width: 3)
                            : BorderSide.none,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          nama,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: compact ? 9 : 10,
                            fontWeight:
                                aktif ? FontWeight.w700 : FontWeight.w400,
                            color: aktif
                                ? th.activeColor
                                : DisplayThemeModeExt.white54,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          jam,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: compact ? 16 : 20,
                            fontWeight: FontWeight.bold,
                            color: aktif
                                ? Colors.white
                                : DisplayThemeModeExt.white70,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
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

  DateTime? _parseJam(String jam) {
    try {
      final p = jam.split(':');
      if (p.length != 2) return null;
      return DateTime(
          now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
    } catch (_) {
      return null;
    }
  }

  /// Cari waktu salat berikutnya — identik dengan logika nextTime di
  /// HeaderCard._updatePrayerState().
  ///
  /// Item yang jam efektifnya melewati tengah malam (mis. Akhir Isya 00:xx
  /// sebenarnya jatuh ESOK HARI) digeser +1 hari sebelum dibandingkan
  /// dengan [now], sehingga urutan pencarian tetap valid.
  ({String nama, Duration sisa})? get _nextSalat {
    if (waktuSalat.isEmpty) return null;

    for (int i = 0; i < waktuSalat.length; i++) {
      final waktu = _parseJam(waktuSalat[i]['jam'] as String);
      if (waktu == null) continue;

      // Tentukan apakah item ini secara efektif jatuh di hari berikutnya:
      // jika ada item sebelumnya (i > 0) yang jam-nya LEBIH BESAR dari
      // jam item ini, berarti item ini melewati tengah malam.
      bool lintasTengahMalam = false;
      if (i > 0) {
        final prevWaktu = _parseJam(waktuSalat[i - 1]['jam'] as String);
        if (prevWaktu != null && waktu.isBefore(prevWaktu)) {
          lintasTengahMalam = true;
        }
      }
      final waktuEfektif =
          lintasTengahMalam ? waktu.add(const Duration(days: 1)) : waktu;

      if (waktuEfektif.isAfter(now)) {
        return (
          nama: waktuSalat[i]['nama'] as String,
          sisa: waktuEfektif.difference(now),
        );
      }
    }

    // Semua waktu sudah lewat → next = Subuh esok hari
    final first = _parseJam(waktuSalat.first['jam'] as String);
    if (first == null) return null;
    final besok = first.add(const Duration(days: 1));
    return (
      nama: waktuSalat.first['nama'] as String,
      sisa: besok.difference(now)
    );
  }

  String _fmtSisa(Duration d) {
    final dur = d.isNegative ? Duration.zero : d;
    final totalJam = dur.inHours;
    final m = (dur.inMinutes % 60).toString().padLeft(2, '0');
    final s = (dur.inSeconds % 60).toString().padLeft(2, '0');
    return '$totalJam:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final next = _nextSalat;
    if (next == null) return const SizedBox.shrink();

    final gold = DisplayThemeModeExt.gold;
    final activeColor = forceAccentColor ?? config.theme.activeColor;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        // ── Opacity diturunkan (dari 0.6) — supaya badge tidak jadi ──
        // blok hitam pekat di atas latar header yang sekarang berwarna,
        // lebih menyatu tapi tetap terbaca kontras.
        color: Colors.black.withValues(alpha: 0.60),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold.withValues(alpha: 0.3)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.access_time_outlined,
            color: activeColor, size: compact ? 12 : 13),
        const SizedBox(width: 6),
        Text(
          'Menjelang ${next.nama}',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: compact ? 10 : 11,
            color: Colors.white.withValues(alpha: 0.9),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(width: 8),
        Text(
          _fmtSisa(next.sisa),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: compact ? 11 : 13,
            fontWeight: FontWeight.bold,
            color: activeColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ]),
    );
  }
}
