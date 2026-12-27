import 'package:flutter/material.dart';
import '../models/display_config.dart';
import 'dart:async';

class RunningTextZone extends StatefulWidget {
  final DisplayConfig config;

  const RunningTextZone({super.key, required this.config});

  @override
  State<RunningTextZone> createState() => _RunningTextZoneState();
}

class _RunningTextZoneState extends State<RunningTextZone> {
  late ScrollController _ctrl;
  Timer? _timer;
  double _offset = 0;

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
    return items.join('     ✦     ');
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
      if (_offset >= max) _offset = 0;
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
    final bgCol = widget.config.runningTextBgColor;
    final txCol = widget.config.runningTextColor;

    return Container(
      height: 34,
      color: bgCol,
      child: SingleChildScrollView(
        controller: _ctrl,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: Row(children: [
          const SizedBox(width: 20),
          // Repeat text 3x supaya seamless
          for (int i = 0; i < 3; i++) ...[
            Text(
              text,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: txCol,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 80),
          ],
        ]),
      ),
    );
  }
}
