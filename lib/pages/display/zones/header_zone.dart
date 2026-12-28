import 'package:flutter/material.dart';
import '../models/display_config.dart';
import '../widgets/ornaments.dart';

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

  String get _jamMenit => '${now.hour.toString().padLeft(2, '0')}:'
      '${now.minute.toString().padLeft(2, '0')}';
  String get _detik => now.second.toString().padLeft(2, '0');

  String get _hijriah => tanggalHijriah.contains('|')
      ? tanggalHijriah.split('|').last.trim()
      : tanggalHijriah;

  bool get _adaLokasi =>
      locationName.isNotEmpty && locationName != 'Menunggu GPS...';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 24,
        compact ? 8 : 12,
        compact ? 16 : 24,
        0,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.45),
            Colors.black.withValues(alpha: 0.10),
          ],
        ),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        compact ? _buildCompact() : _buildFull(),
        SizedBox(height: compact ? 8 : 10),
        // Garis emas memudar sebagai batas bawah header.
        const GoldRule(star: false),
      ]),
    );
  }

  /// Jam besar: jam:menit (gading) + detik kecil (emas).
  Widget _jamWidget(double size) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        FixedDigits(
          _jamMenit,
          style: TextStyle(
            fontFamily: Iluminasi.serif,
            fontSize: size,
            fontWeight: FontWeight.w700,
            color: Iluminasi.ivory,
            height: 1.0,
          ),
          digitWidth: 0.56,
          separatorWidth: 0.26,
        ),
        SizedBox(width: size * 0.08),
        FixedDigits(
          _detik,
          style: TextStyle(
            fontFamily: Iluminasi.serif,
            fontSize: size * 0.5,
            fontWeight: FontWeight.w700,
            color: Iluminasi.goldLight,
            height: 1.0,
          ),
          digitWidth: 0.56,
        ),
      ],
    );
  }

  Widget _buildFull() {
    final koordinat = _formatKoordinat();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Kiri: Hijriah (utama, serif emas) + Masehi (sekunder)
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_hijriah.isNotEmpty)
                Text(
                  _hijriah,
                  style: const TextStyle(
                    fontFamily: Iluminasi.serif,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Iluminasi.goldLight,
                    height: 1.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              Text(
                _tanggalM,
                style: const TextStyle(
                  fontFamily: Iluminasi.sans,
                  fontSize: 12.5,
                  color: Iluminasi.ivoryMuted,
                  letterSpacing: 0.3,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),

        // Tengah: nama masjid + ornamen + lokasi
        Expanded(
          flex: 4,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                config.namaMasjid,
                style: const TextStyle(
                  fontFamily: Iluminasi.serif,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Iluminasi.goldLight,
                  height: 1.15,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(
                width: 220,
                child: GoldRule(starSize: 7),
              ),
              const SizedBox(height: 3),
              if (_adaLokasi)
                Text(
                  locationName,
                  style: const TextStyle(
                    fontFamily: Iluminasi.sans,
                    fontSize: 11,
                    color: Iluminasi.ivoryMuted,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              if (koordinat.isNotEmpty)
                Text(
                  koordinat,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9.5,
                    color: Iluminasi.ivoryFaint,
                    letterSpacing: 0.2,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),

        // Kanan: jam
        Expanded(
          flex: 3,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _jamWidget(56),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompact() {
    final koordinat = _formatKoordinat();

    return Row(children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              config.namaMasjid,
              style: const TextStyle(
                fontFamily: Iluminasi.serif,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Iluminasi.goldLight,
                height: 1.15,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (_adaLokasi)
              Text(
                locationName,
                style: const TextStyle(
                  fontFamily: Iluminasi.sans,
                  fontSize: 9.5,
                  color: Iluminasi.ivoryMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (koordinat.isNotEmpty)
              Text(
                koordinat,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 8,
                  color: Iluminasi.ivoryFaint,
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
          _jamWidget(30),
          const SizedBox(height: 2),
          if (_hijriah.isNotEmpty)
            Text(
              _hijriah,
              style: const TextStyle(
                fontFamily: Iluminasi.serif,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Iluminasi.goldLight,
                height: 1.2,
              ),
            ),
          Text(
            _tanggalM,
            style: const TextStyle(
              fontFamily: Iluminasi.sans,
              fontSize: 9.5,
              color: Iluminasi.ivoryMuted,
            ),
          ),
        ],
      ),
    ]);
  }
}
