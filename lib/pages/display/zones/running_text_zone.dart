import 'package:flutter/material.dart';
import '../models/display_config.dart';
import '../widgets/minimalis.dart';
import '../widgets/ornaments.dart';
import 'dart:async';

class RunningTextZone extends StatefulWidget {
  final DisplayConfig config;

  /// Layar Minimalis: pita toska polos, huruf sans.
  final bool minimalis;

  const RunningTextZone(
      {super.key, required this.config, this.minimalis = false});

  @override
  State<RunningTextZone> createState() => _RunningTextZoneState();
}

class _RunningTextZoneState extends State<RunningTextZone> {
  late ScrollController _ctrl;
  Timer? _timer;
  double _offset = 0;

  /// Lebar satu perulangan (teks + jarak), diisi saat build. Dipakai agar
  /// gulir berulang mulus tanpa lompatan.
  double _unit = 0;

  double get _speed => switch (widget.config.runningTextSpeed) {
        RunningTextSpeed.lambat => 0.5,
        RunningTextSpeed.normal => 1.2,
        RunningTextSpeed.cepat => 2.5,
      };

  String get _fullText {
    final items = widget.config.runningTextItems
        .where((e) => e.aktif)
        .map((e) => e.teks)
        .toList();
    if (items.isEmpty) return 'PERSIS TIMES — Hisab Hakiki';
    return items.join('     ۞     ');
  }

  @override
  void initState() {
    super.initState();
    _ctrl = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScroll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _startScroll() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!_ctrl.hasClients) return;
      _offset += _speed;
      final max = _ctrl.position.maxScrollExtent;
      if (max <= 0) return;
      if (_unit > 0 && _offset >= _unit) {
        _offset -= _unit; // tampilan identik → sambungan tak terlihat
      } else if (_offset >= max) {
        _offset = 0;
      }
      _ctrl.jumpTo(_offset);
    });
  }

  @override
  void didUpdateWidget(RunningTextZone old) {
    super.didUpdateWidget(old);
    if (old.config.runningTextSpeed != widget.config.runningTextSpeed) {
      _startScroll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = _fullText;
    final mini = widget.minimalis;
    // Warna bawaan (hijau tua) diganti toska di layar Minimalis; warna
    // pilihan pengguna tetap dihormati.
    final bgCol =
        mini && widget.config.runningTextBgColor.toARGB32() == 0xFF0D3B1F
            ? Minimalis.toska
            : widget.config.runningTextBgColor;
    final txCol = widget.config.runningTextColor;
    final style = TextStyle(
      fontFamily: mini ? Minimalis.sans : Iluminasi.serif,
      fontSize: 18,
      height: 1.3,
      color: txCol,
    );
    const gap = 80.0;

    return Container(
      // Selalu selebar layar, berapa pun panjang teksnya.
      width: double.infinity,
      height: 38,
      decoration: BoxDecoration(
        color: bgCol,
        border: mini
            ? null
            : Border(
                top: BorderSide(
                    color: Iluminasi.gold.withValues(alpha: 0.6), width: 1),
              ),
      ),
      child: LayoutBuilder(builder: (context, c) {
        // Ulangi teks sampai minimal 2x lebar layar, supaya selalu ada
        // jarak untuk digulir (layar TV lebar + teks pendek sebelumnya
        // membuat teks diam) dan perulangannya tampak menyambung.
        final tp = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final unit = tp.width + gap;
        tp.dispose();
        _unit = unit;
        final repeat =
            unit <= 0 ? 3 : ((c.maxWidth * 2) / unit).ceil().clamp(3, 200);

        return SingleChildScrollView(
          controller: _ctrl,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(children: [
            const SizedBox(width: 20),
            for (int i = 0; i < repeat; i++) ...[
              Text(text, style: style, maxLines: 1, softWrap: false),
              const SizedBox(width: gap),
            ],
          ]),
        );
      }),
    );
  }
}
