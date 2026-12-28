// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/zones/header_zone_sidebar.dart
//
// Header khusus template Sidebar & Jam — gaya kotak nama masjid cream
// + baris tanggal gradasi hijau + slot countdown "Menjelang [Waktu
// Salat]". Sengaja dipisah dari HeaderZone (zones/header_zone.dart,
// dipakai Klasik & Portrait) karena tampilannya beda total, bukan
// cuma soal warna.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../models/display_config.dart';
import '../widgets/ornaments.dart';

class HeaderZoneSidebar extends StatelessWidget {
  final DateTime now;
  final DisplayConfig config;
  final String tanggalHijriah;
  final String locationName;

  final double? latitude;
  final double? longitude;
  final double? elevation;

  /// Slot opsional untuk widget countdown "Menjelang [Waktu Salat]"
  /// (mis. NextSalatBadge). HeaderZoneSidebar tidak tahu/peduli
  /// isinya apa — cukup ditaruh di posisi yang sudah ditentukan
  /// (baris atas, sebelah kiri sebelum nama masjid).
  final Widget? nextSalatBadge;

  const HeaderZoneSidebar({
    super.key,
    required this.now,
    required this.config,
    required this.tanggalHijriah,
    required this.locationName,
    this.latitude,
    this.longitude,
    this.elevation,
    this.nextSalatBadge,
  });

  static const _dateBarGreenLight = Color(0xFF1E5240);
  static const _dateBarGreenDark = Color(0xFF0A271D);
  static const _headerHPad = 20.0;
  static const _namaBoxCream = Color(0xFFF3E6C4);
  static const _namaBoxTextDark = Color(0xFF2E2310);

  static const _namaHari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Ahad',
  ];
  static const _namaBulan = [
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

  String get _hari => _namaHari[now.weekday - 1];
  String get _bulan => _namaBulan[now.month - 1];
  String get _tanggalM => '$_hari, ${now.day} $_bulan ${now.year}';
  String get _jam => '${now.hour.toString().padLeft(2, '0')}:'
      '${now.minute.toString().padLeft(2, '0')}:'
      '${now.second.toString().padLeft(2, '0')}';

  String _formatKoordinat() {
    if (latitude == null || longitude == null) return '';

    String dms(double deg, List<String> posNeg) {
      final abs = deg.abs();
      final d = abs.floor();
      final mRaw = (abs - d) * 60;
      final m = mRaw.floor();
      final s = ((mRaw - m) * 60);
      final sStr = s.toStringAsFixed(2);
      final dir = deg >= 0 ? posNeg[0] : posNeg[1];
      return "$d° $m' $sStr\" $dir";
    }

    final lat = dms(latitude!, ['LU', 'LS']);
    final lon = dms(longitude!, ['BT', 'BB']);
    final elStr =
        elevation != null ? ' | ${elevation!.toStringAsFixed(0)} Mdpl' : '';
    return '$lat | $lon$elStr';
  }

  @override
  Widget build(BuildContext context) {
    final gold = DisplayThemeModeExt.gold;
    final koordinat = _formatKoordinat();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Kotak Nama Masjid + lokasi + koordinat ──
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: _headerHPad,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFBF4E2), _namaBoxCream],
            ),
            border: Border(
              bottom: BorderSide(color: gold, width: 1.5),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 28),
                    child: nextSalatBadge ?? const SizedBox.shrink(),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    config.namaMasjid,
                    style: TextStyle(
                      fontFamily: Iluminasi.serif,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: _namaBoxTextDark,
                      height: 1.15,
                    ),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (locationName.isNotEmpty &&
                      locationName != 'Menunggu GPS...')
                    Text(
                      locationName,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: _namaBoxTextDark.withValues(alpha: 0.75),
                      ),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (koordinat.isNotEmpty)
                    Text(
                      koordinat,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9.5,
                        color: _namaBoxTextDark.withValues(alpha: 0.6),
                        letterSpacing: 0.2,
                      ),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ],
          ),
        ),

        // ── Baris tanggal: Masehi + Hijriah + JAM DIGITAL ──
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [_dateBarGreenDark, _dateBarGreenLight],
            ),
          ),
          padding:
              const EdgeInsets.symmetric(horizontal: _headerHPad, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              KhatamStar(size: 9, color: gold),
              const SizedBox(width: 8),
              Flexible(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: _tanggalM,
                      style: const TextStyle(
                        fontFamily: Iluminasi.sans,
                        fontSize: 13,
                        color: Iluminasi.ivory,
                      ),
                    ),
                    if (tanggalHijriah.isNotEmpty) ...[
                      TextSpan(
                        text: '   ',
                        style: TextStyle(color: gold),
                      ),
                      TextSpan(
                        text: tanggalHijriah.contains('|')
                            ? tanggalHijriah.split('|').last.trim()
                            : tanggalHijriah,
                        style: const TextStyle(
                          fontFamily: Iluminasi.serif,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Iluminasi.goldLight,
                        ),
                      ),
                    ],
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 18),
              SizedBox(
                height: 18,
                child: GoldRuleVertical(color: gold.withValues(alpha: 0.6)),
              ),
              const SizedBox(width: 18),
              FixedDigits(
                _jam,
                style: const TextStyle(
                  fontFamily: Iluminasi.serif,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Iluminasi.ivory,
                  height: 1.0,
                ),
                digitWidth: 0.56,
                separatorWidth: 0.28,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
