import 'package:flutter/material.dart';
import '../models/display_config.dart';
import '../widgets/ornaments.dart';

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

  /// Tinggi bar — dipakai template untuk memposisikan NextSalatBadge.
  static double heightFor({required bool compact}) => compact ? 74 : 92;

  @override
  Widget build(BuildContext context) {
    final th = config.theme;
    final items = _filteredSalat;
    final height = heightFor(compact: compact);
    final aktifMap = _computeAktifMap();

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.35),
            Colors.black.withValues(alpha: 0.65),
          ],
        ),
      ),
      child: Column(children: [
        GoldRule(star: false, color: Iluminasi.gold.withValues(alpha: 0.7)),
        Expanded(
          child: items.isEmpty
              ? const SizedBox.shrink()
              : Row(
                  children: [
                    for (final (i, w) in items.indexed) ...[
                      if (i > 0)
                        Padding(
                          padding:
                              EdgeInsets.symmetric(vertical: compact ? 10 : 14),
                          child: GoldRuleVertical(
                            color: Iluminasi.gold.withValues(alpha: 0.35),
                          ),
                        ),
                      Expanded(
                        child: _SalatCell(
                          nama: w['nama'] as String,
                          jam: w['jam'] as String,
                          aktif: aktifMap[waktuSalat.indexOf(w)] ?? false,
                          accent: th.activeColor,
                          compact: compact,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ]),
    );
  }
}

class _SalatCell extends StatelessWidget {
  final String nama;
  final String jam;
  final bool aktif;
  final Color accent;
  final bool compact;

  const _SalatCell({
    required this.nama,
    required this.jam,
    required this.aktif,
    required this.accent,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final arab = Iluminasi.arabOf(nama);

    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (arab != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                arab,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: Iluminasi.serif,
                  fontSize: compact ? 14 : 18,
                  height: 1.25,
                  color:
                      aktif ? accent : Iluminasi.gold.withValues(alpha: 0.75),
                ),
              ),
            ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              nama,
              style: TextStyle(
                fontFamily: Iluminasi.sans,
                fontSize: compact ? 8.5 : 10,
                letterSpacing: 0.6,
                fontWeight: aktif ? FontWeight.w500 : FontWeight.w400,
                color: aktif ? Iluminasi.ivory : Iluminasi.ivoryFaint,
              ),
            ),
          ),
          SizedBox(height: compact ? 1 : 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              jam,
              style: TextStyle(
                fontFamily: Iluminasi.serif,
                fontSize: compact ? 21 : 28,
                fontWeight: FontWeight.w700,
                height: 1.05,
                color: aktif ? Iluminasi.ivory : Iluminasi.ivoryMuted,
              ),
            ),
          ),
        ],
      ),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      decoration: BoxDecoration(
        gradient: aktif
            ? RadialGradient(
                center: const Alignment(0, -0.2),
                radius: 1.1,
                colors: [
                  accent.withValues(alpha: 0.22),
                  accent.withValues(alpha: 0.0),
                ],
              )
            : null,
      ),
      child: aktif
          ? Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: content),
              // Garis emas atas & bawah + bintang penanda waktu aktif.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: GoldRule(star: false, color: accent, thickness: 2),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: GoldRule(star: false, color: accent, thickness: 2),
              ),
              Positioned(
                top: compact ? -4 : -5,
                left: 0,
                right: 0,
                child: Center(
                  child: KhatamStar(size: compact ? 9 : 11, color: accent),
                ),
              ),
            ])
          : content,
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
