import 'package:flutter/material.dart';
import '../models/display_config.dart';

class HeaderZone extends StatelessWidget {
  final DateTime now;
  final DisplayConfig config;
  final String tanggalHijriah;
  final String locationName;
  final bool compact;

  // ── Parameter koordinat baru ──
  final double? latitude;
  final double? longitude;
  final double? elevation;

  const HeaderZone({
    super.key,
    required this.now,
    required this.config,
    required this.tanggalHijriah,
    required this.locationName,
    this.compact = false,
    this.latitude,
    this.longitude,
    this.elevation,
  });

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

  /// Format koordinat seperti di tab home:
  /// -6° 58' 15.91" LS | 107° 31' 2.77" BT | 738 Mdpl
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
    final th = config.theme;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 20,
        vertical: compact ? 6 : 10,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        border: Border(
          bottom: BorderSide(
            color: gold.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
      ),
      child: compact ? _buildCompact(gold) : _buildFull(gold, th),
    );
  }

  Widget _buildFull(Color gold, DisplayThemeMode th) {
    final koordinat = _formatKoordinat();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Kiri: tanggal Masehi + Hijriah (left-aligned)
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _tanggalM,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: DisplayThemeModeExt.white70,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.left,
              ),
              if (tanggalHijriah.isNotEmpty)
                Text(
                  tanggalHijriah.contains('|')
                      ? tanggalHijriah.split('|').last.trim()
                      : tanggalHijriah,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: gold.withValues(alpha: 0.9),
                  ),
                  textAlign: TextAlign.left,
                ),
            ],
          ),
        ),

        // Tengah: nama masjid + lokasi + koordinat (center-aligned)
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                config.namaMasjid,
                style: TextStyle(
                  fontFamily: 'ElMessiri',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: gold,
                  height: 1.1,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (locationName.isNotEmpty && locationName != 'Menunggu GPS...')
                Text(
                  locationName,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: DisplayThemeModeExt.white54,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              // ── Koordinat ──
              if (koordinat.isNotEmpty)
                Text(
                  koordinat,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9.5,
                    color: DisplayThemeModeExt.white54.withValues(alpha: 0.7),
                    letterSpacing: 0.2,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),

        // Kanan: jam besar (tetap)
        Expanded(
          flex: 3,
          child: Text(
            _jam,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 40,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 2,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Widget _buildCompact(Color gold) {
    final koordinat = _formatKoordinat();

    return Row(children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              config.namaMasjid,
              style: TextStyle(
                fontFamily: 'ElMessiri',
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: gold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (locationName.isNotEmpty && locationName != 'Menunggu GPS...')
              Text(
                locationName,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9,
                  color: DisplayThemeModeExt.white54,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (koordinat.isNotEmpty)
              Text(
                koordinat,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 8,
                  color: DisplayThemeModeExt.white54.withValues(alpha: 0.7),
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(_jam,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontFeatures: [FontFeature.tabularFigures()],
              )),
          Text(_tanggalM,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: DisplayThemeModeExt.white70,
              )),
        ],
      ),
    ]);
  }
}
