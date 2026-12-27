// ══════════════════════════════════════════════════════════════════
// PAGE: EditFieldPage - Edit field untuk lokasi/elevasi/timezone
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../providers/location_provider.dart';
import '../../../theme/app_theme.dart';

class EditFieldPage extends StatefulWidget {
  final String title;
  final String fieldKey;
  final String initialValue;
  final bool isNumeric;
  final bool allowNegative;
  final bool allowDecimal;

  const EditFieldPage({
    super.key,
    required this.title,
    required this.fieldKey,
    required this.initialValue,
    this.isNumeric = true,
    this.allowNegative = true,
    this.allowDecimal = true,
  });

  @override
  State<EditFieldPage> createState() => EditFieldPageState();
}

class EditFieldPageState extends State<EditFieldPage> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _getCleanValue());
  }

  String _getCleanValue() {
    if (!widget.isNumeric) return widget.initialValue;

    String value = widget.initialValue
        .replaceAll('°', '')
        .replaceAll("'", '')
        .replaceAll('"', '')
        .replaceAll(' BT', '')
        .replaceAll(' LS', '')
        .replaceAll(' Mdpl', '')
        .replaceAll('UTC ', '')
        .replaceAll('+', '')
        .replaceAll(' ', '')
        .trim();

    return value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F0),
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
          ),
        ),
        backgroundColor: AppTheme.mediumGreen,
        elevation: 2,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppTheme.mediumGreen.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: AppTheme.mediumGreen, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Nilai saat ini: ${widget.initialValue}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          color: AppTheme.darkGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Masukkan nilai baru',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _controller,
                keyboardType: widget.isNumeric
                    ? const TextInputType.numberWithOptions(
                        decimal: true, signed: true)
                    : TextInputType.text,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: _getHintText(),
                  hintStyle: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    color: Colors.grey[400],
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppTheme.mediumGreen, width: 2),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                inputFormatters: widget.isNumeric
                    ? [
                        FilteringTextInputFormatter.allow(
                          RegExp(widget.allowNegative
                              ? r'^[+-]?\d*\.?\d*'
                              : r'^\d*\.?\d*'),
                        ),
                      ]
                    : null,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nilai tidak boleh kosong';
                  }
                  if (widget.isNumeric) {
                    final num? parsed = num.tryParse(value.trim());
                    if (parsed == null) {
                      return 'Masukkan angka yang valid';
                    }

                    switch (widget.fieldKey) {
                      case 'latitude':
                        if (parsed.abs() > 90) {
                          return 'Latitude harus antara -90° sampai 90°';
                        }
                        break;
                      case 'longitude':
                        if (parsed.abs() > 180) {
                          return 'Longitude harus antara -180° sampai 180°';
                        }
                        break;
                      case 'elevation':
                        if (parsed < -500 || parsed > 20000) {
                          return 'Elevasi tidak realistis';
                        }
                        break;
                      case 'timezone':
                        if (parsed < -12 || parsed > 14) {
                          return 'Timezone harus antara -12 sampai +14';
                        }
                        break;
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Text(
                _getHelperText(),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_rounded, size: 20),
                  label: const Text(
                    'Simpan',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2d6a3f),
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  String _getHintText() {
    switch (widget.fieldKey) {
      case 'latitude':
        return 'Contoh: -8.65 (desimal) atau -8 39 00 (DMS)';
      case 'longitude':
        return 'Contoh: 115.2167 (desimal) atau 115 13 00 (DMS)';
      case 'elevation':
        return 'Contoh: 100';
      case 'timezone':
        return 'Contoh: 7 (WIB), 9.5 (Australia)';
      case 'locationName':
        return 'Contoh: Bandung, Jawa Barat';
      default:
        return 'Masukkan nilai';
    }
  }

  String _getHelperText() {
    switch (widget.fieldKey) {
      case 'latitude':
        return '• Gunakan format desimal (contoh: -8.65)\n• Latitude Selatan = negatif, Utara = positif';
      case 'longitude':
        return '• Gunakan format desimal (contoh: 115.2167)\n• Longitude Barat = negatif, Timur = positif';
      case 'elevation':
        return '• Masukkan dalam meter di atas permukaan laut';
      case 'timezone':
        return '• Masukkan offset dari UTC (contoh: 7 untuk WIB, -5 untuk EST)';
      case 'locationName':
        return '• Nama lokasi untuk ditampilkan di header';
      default:
        return '';
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final value = _controller.text.trim();
    final location = context.read<LocationProvider>();

    switch (widget.fieldKey) {
      case 'latitude':
        final parsed = double.parse(value);
        location.setManualLatitude(parsed);
        break;
      case 'longitude':
        final parsed = double.parse(value);
        location.setManualLongitude(parsed);
        break;
      case 'elevation':
        final parsed = double.parse(value);
        location.setManualElevation(parsed);
        break;
      case 'timezone':
        final parsed = double.parse(value);
        location.setManualTimezoneOffset(parsed);
        break;
      case 'locationName':
        location.setManualLocationName(value);
        break;
    }

    HapticFeedback.mediumImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Color(0xFF2d6a3f), size: 20),
            SizedBox(width: 10),
            Text(
              'Berhasil disimpan',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );

    Navigator.pop(context, true);
  }
}
