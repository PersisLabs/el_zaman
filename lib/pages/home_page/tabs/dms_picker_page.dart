// ═══════════════════════════════════════════════════════════════════
// PAGE: DmsPickerPage - Picker untuk Latitude/Longitude (DMS)
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../theme/app_theme.dart';

class DmsPickerPage extends StatefulWidget {
  final String title;
  final String fieldKey; // 'latitude' atau 'longitude'
  final double initialValue;

  const DmsPickerPage({
    super.key,
    required this.title,
    required this.fieldKey,
    required this.initialValue,
  });

  @override
  State<DmsPickerPage> createState() => DmsPickerPageState();
}

class DmsPickerPageState extends State<DmsPickerPage> {
  late int _derajat;
  late int _menit;
  late int _detik;
  late bool _positif;

  late final TextEditingController _cDeg;
  late final TextEditingController _cMin;
  late final TextEditingController _cSec;

  final FocusNode _fDeg = FocusNode();
  final FocusNode _fMin = FocusNode();
  final FocusNode _fSec = FocusNode();

  int _activeField = -1; // 0=derajat, 1=menit, 2=detik, -1=none

  bool get _isLatitude => widget.fieldKey == 'latitude';
  int get _maxDeg => _isLatitude ? 90 : 180;

  // ─── INIT ──────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _parseInitialValue();

    _cDeg = TextEditingController(text: _fmt(_derajat, _maxDeg > 99 ? 3 : 2));
    _cMin = TextEditingController(text: _fmt(_menit, 2));
    _cSec = TextEditingController(text: _fmt(_detik, 2));

    _fDeg.addListener(() {
      if (_fDeg.hasFocus) setState(() => _activeField = 0);
    });
    _fMin.addListener(() {
      if (_fMin.hasFocus) setState(() => _activeField = 1);
    });
    _fSec.addListener(() {
      if (_fSec.hasFocus) setState(() => _activeField = 2);
    });
  }

  void _parseInitialValue() {
    double val = widget.initialValue;
    _positif = val >= 0;
    val = val.abs();
    _derajat = val.floor();
    final rem = (val - _derajat) * 60;
    _menit = rem.floor();
    _detik = ((rem - _menit) * 60).round();
    if (_derajat > _maxDeg) _derajat = _maxDeg;
  }

  @override
  void dispose() {
    _cDeg.dispose();
    _cMin.dispose();
    _cSec.dispose();
    _fDeg.dispose();
    _fMin.dispose();
    _fSec.dispose();
    super.dispose();
  }

  // ─── HELPER ───────────────────────────────────────────

  String _fmt(int v, int pad) => v.toString().padLeft(pad, '0');

  double get _result {
    final dec = _derajat + _menit / 60.0 + _detik / 3600.0;
    return _positif ? dec : -dec;
  }

  void _syncControllers() {
    _cDeg.text = _fmt(_derajat, _maxDeg > 99 ? 3 : 2);
    _cMin.text = _fmt(_menit, 2);
    _cSec.text = _fmt(_detik, 2);
  }

  // ─── ARROW BUTTONS ─────────────────────────────────────

  void _increment(int field) {
    setState(() {
      switch (field) {
        case 0:
          if (_derajat < _maxDeg) _derajat++;
          break;
        case 1:
          if (_menit < 59) {
            _menit++;
          } else {
            _menit = 0;
            if (_derajat < _maxDeg) _derajat++;
          }
          break;
        case 2:
          if (_detik < 59) {
            _detik++;
          } else {
            _detik = 0;
            if (_menit < 59) {
              _menit++;
            } else {
              _menit = 0;
              if (_derajat < _maxDeg) _derajat++;
            }
          }
          break;
      }
      _syncControllers();
    });
  }

  void _decrement(int field) {
    setState(() {
      switch (field) {
        case 0:
          if (_derajat > 0) _derajat--;
          break;
        case 1:
          if (_menit > 0) {
            _menit--;
          } else {
            _menit = 59;
            if (_derajat > 0) _derajat--;
          }
          break;
        case 2:
          if (_detik > 0) {
            _detik--;
          } else {
            _detik = 59;
            if (_menit > 0) {
              _menit--;
            } else {
              _menit = 59;
              if (_derajat > 0) _derajat--;
            }
          }
          break;
      }
      _syncControllers();
    });
  }

  // ─── KEYBOARD INPUT ────────────────────────────────────

  void _onDegChanged(String val) {
    final v = int.tryParse(val) ?? 0;
    setState(() => _derajat = v.clamp(0, _maxDeg));
  }

  void _onMinChanged(String val) {
    final v = int.tryParse(val) ?? 0;
    setState(() => _menit = v.clamp(0, 59));
  }

  void _onSecChanged(String val) {
    final v = int.tryParse(val) ?? 0;
    setState(() => _detik = v.clamp(0, 59));
  }

  void _onDegSubmitted(String val) {
    _derajat = (int.tryParse(val) ?? 0).clamp(0, _maxDeg);
    _cDeg.text = _fmt(_derajat, _maxDeg > 99 ? 3 : 2);
    _fMin.requestFocus();
  }

  void _onMinSubmitted(String val) {
    _menit = (int.tryParse(val) ?? 0).clamp(0, 59);
    _cMin.text = _fmt(_menit, 2);
    _fSec.requestFocus();
  }

  void _onSecSubmitted(String val) {
    _detik = (int.tryParse(val) ?? 0).clamp(0, 59);
    _cSec.text = _fmt(_detik, 2);
    _fSec.unfocus();
    setState(() => _activeField = -1);
  }

  // ─── BUILD ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final arah =
        _positif ? (_isLatitude ? 'U' : 'T') : (_isLatitude ? 'S' : 'B');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          FocusScope.of(context).unfocus();
          Navigator.pop(context, _result);
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.mediumGreen,
        appBar: AppBar(
          backgroundColor: AppTheme.mediumGreen,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(
            widget.title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            setState(() => _activeField = -1);
          },
          child: Column(
            children: [
              const SizedBox(height: 56),

              // ── Baris Picker ─
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildField(
                    field: 0,
                    controller: _cDeg,
                    focusNode: _fDeg,
                    suffix: '°',
                    onChanged: _onDegChanged,
                    onSubmitted: _onDegSubmitted,
                    maxLen: _maxDeg > 99 ? 3 : 2,
                    width: _maxDeg > 99 ? 100.0 : 82.0,
                    inputAction: TextInputAction.next,
                  ),
                  const SizedBox(width: 6),
                  _buildField(
                    field: 1,
                    controller: _cMin,
                    focusNode: _fMin,
                    suffix: '\u2032', // ′
                    onChanged: _onMinChanged,
                    onSubmitted: _onMinSubmitted,
                    inputAction: TextInputAction.next,
                  ),
                  const SizedBox(width: 6),
                  _buildField(
                    field: 2,
                    controller: _cSec,
                    focusNode: _fSec,
                    suffix: '\u2033', // ″
                    onChanged: _onSecChanged,
                    onSubmitted: _onSecSubmitted,
                    inputAction: TextInputAction.done,
                  ),
                  const SizedBox(width: 6),
                  _buildDirectionColumn(arah),
                ],
              ),

              const SizedBox(height: 28),

              // ── Tampilan desimal ──
              Text(
                '${_result.toStringAsFixed(6)}°',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  color: Colors.white60,
                  letterSpacing: 0.8,
                ),
              ),

              const SizedBox(height: 12),

              // ── Hint ──
              const Text(
                'Ketuk angka untuk input keyboard',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: Colors.white54,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── WIDGET FIELD ──────────────────────────────────────

  Widget _buildField({
    required int field,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String suffix,
    required ValueChanged<String> onChanged,
    required ValueChanged<String> onSubmitted,
    int maxLen = 2,
    double width = 82.0,
    TextInputAction inputAction = TextInputAction.next,
  }) {
    final active = _activeField == field;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ▲
        GestureDetector(
          onTap: () => _increment(field),
          child: const Icon(
            Icons.arrow_drop_up,
            color: Colors.white,
            size: 44,
          ),
        ),

        // Kotak nilai — angka besar + simbol superscript di kanan atas
        Container(
          width: width,
          height: 64,
          decoration: BoxDecoration(
            color:
                active ? AppTheme.gold.withValues(alpha: 0.15) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color:
                  active ? AppTheme.gold : Colors.white.withValues(alpha: 0.4),
              width: active ? 1.5 : 1.0,
            ),
          ),
          child: Stack(
            children: [
              // Angka (TextField) — ditengahkan
              Positioned.fill(
                child: Padding(
                  // Geser sedikit ke kiri supaya tidak tertutup simbol
                  padding: EdgeInsets.only(
                    right: suffix == '°' ? 16 : 14,
                    bottom: 2,
                  ),
                  child: Align(
                    alignment: Alignment.center,
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      textAlignVertical: TextAlignVertical.center,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(maxLen),
                      ],
                      onChanged: onChanged,
                      onSubmitted: onSubmitted,
                      textInputAction: inputAction,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.darkGreen,
                        height: 1.0,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      cursorColor: AppTheme.gold,
                      cursorWidth: 2,
                    ),
                  ),
                ),
              ),

              // Simbol superscript — pojok kanan atas
              Positioned(
                top: 6,
                right: 6,
                child: Text(
                  suffix,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    // ° sedikit lebih besar dari ′ dan ″
                    fontSize: suffix == '°' ? 18 : 16,
                    fontWeight: FontWeight.w600,
                    color: active
                        ? AppTheme.gold
                        : AppTheme.darkGreen.withValues(alpha: 0.6),
                    height: 1.0,
                  ),
                ),
              ),
            ],
          ),
        ),

        // ▼
        GestureDetector(
          onTap: () => _decrement(field),
          child: const Icon(
            Icons.arrow_drop_down,
            color: Colors.white,
            size: 44,
          ),
        ),
      ],
    );
  }

  // ─── WIDGET ARAH ───────────────────────────────────────

  Widget _buildDirectionColumn(String arah) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ▲ = positif
        GestureDetector(
          onTap: () => setState(() => _positif = true),
          child: const Icon(
            Icons.arrow_drop_up,
            color: Colors.white70,
            size: 44,
          ),
        ),

        // Huruf arah
        GestureDetector(
          onTap: () => setState(() => _positif = !_positif),
          child: Container(
            width: 56,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              arah,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppTheme.darkGreen,
              ),
            ),
          ),
        ),

        // ▼ = negatif
        GestureDetector(
          onTap: () => setState(() => _positif = false),
          child: const Icon(
            Icons.arrow_drop_down,
            color: Colors.white70,
            size: 44,
          ),
        ),
      ],
    );
  }
}
