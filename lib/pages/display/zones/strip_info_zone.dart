// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/zones/strip_info_zone.dart
//
// Strip tipis di atas bar jadwal: satu info per giliran (lihat
// models/strip_info.dart), berganti tiap [_durasi].
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../models/strip_info.dart';
import '../widgets/minimalis.dart';

class StripInfoZone extends StatefulWidget {
  final List<StripItem> items;
  final DateTime now;
  final double tinggi;

  /// Portrait: judul di baris atas, rincian di baris bawah.
  final bool duaBaris;

  const StripInfoZone({
    super.key,
    required this.items,
    required this.now,
    required this.tinggi,
    this.duaBaris = false,
  });

  @override
  State<StripInfoZone> createState() => _StripInfoZoneState();
}

class _StripInfoZoneState extends State<StripInfoZone> {
  static const _durasi = 8; // detik per info

  int _index = 0;
  int _detik = 0;
  DateTime? _detikTerakhir;

  @override
  void didUpdateWidget(StripInfoZone old) {
    super.didUpdateWidget(old);
    // Maju sekali per detik jam layar (bukan per rebuild).
    final now = widget.now;
    if (_detikTerakhir != null &&
        now.difference(_detikTerakhir!).inSeconds.abs() < 1) {
      return;
    }
    _detikTerakhir = now;
    if (++_detik >= _durasi) {
      _detik = 0;
      if (widget.items.isNotEmpty) {
        _index = (_index + 1) % widget.items.length;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) return SizedBox(height: widget.tinggi);
    final item = items[_index % items.length];
    final t = widget.tinggi;
    // Ukuran huruf: dua baris berbagi tinggi pita.
    final ts = widget.duaBaris ? t * 0.55 : t;

    final judulStyle = TextStyle(
      fontFamily: Minimalis.serif,
      fontSize: ts * 0.54,
      fontWeight: FontWeight.w700,
      height: 1.2,
      color: Minimalis.tinta,
    );
    final isiStyle = TextStyle(
      fontFamily: Minimalis.sans,
      fontSize: ts * 0.46,
      height: 1.2,
      color: Minimalis.tinta,
    );

    final rincian = <Widget>[
      for (final (ikon, teks) in item.isi) ...[
        SizedBox(width: ts * 0.5),
        if (ikon != null) ...[
          Icon(ikon, size: ts * 0.5, color: Minimalis.toska),
          SizedBox(width: ts * 0.1),
        ],
        Text(teks, style: isiStyle),
      ],
      if (item.target != null) ...[
        SizedBox(width: ts * 0.55),
        Text(
          sisaPanjang(item.target!.difference(widget.now)),
          style: isiStyle.copyWith(
            fontWeight: FontWeight.w700,
            color: Minimalis.emas,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ];

    final Widget baris = widget.duaBaris
        ? Column(
            key: ValueKey(_index % items.length),
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.judul, style: judulStyle),
              Row(
                mainAxisSize: MainAxisSize.min,
                // Lewati jarak pembuka: baris ini tidak diawali judul.
                children: rincian.skip(1).toList(),
              ),
            ],
          )
        : Row(
            key: ValueKey(_index % items.length),
            mainAxisSize: MainAxisSize.min,
            children: [Text(item.judul, style: judulStyle), ...rincian],
          );

    return SizedBox(
      height: t,
      child: FractionallySizedBox(
        // Lebar tetap supaya pita tidak melebar-menyempit tiap giliran.
        widthFactor: widget.duaBaris ? 0.94 : 0.82,
        child: KartuMinimalis(
          sudut: BorderRadius.circular(t / 2),
          padding: EdgeInsets.symmetric(horizontal: t * 0.8),
          child: SizedBox(
            height: t,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              child: FittedBox(
                key: ValueKey(_index % items.length),
                fit: BoxFit.scaleDown,
                child: baris,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
