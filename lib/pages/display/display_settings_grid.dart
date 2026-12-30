// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/display_settings_grid.dart
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:persis_times/persis_times.dart';

import '../../providers/location_provider.dart';
import '../../providers/settings_provider.dart';
//import 'models/display_config.dart';
import 'display_settings_pages.dart';
import 'display_page.dart';
import 'services/display_prefs.dart';
import 'services/remote_config_server.dart';
import 'display_petugas_page.dart';
import 'display_remote_page.dart';

// ── Warna brand ─────────────────────────────────────────────────────
const Color _brandGreenDark = Color(0xFF0F3D24);
const Color _brandGreen = Color(0xFF1A5C30);
const Color _brandGreenLight = Color(0xFF2E7D45);
const Color _brandGold = Color(0xFFC9A54C);
const Color _brandCream = Color(0xFFF8F5EE);

// ═══════════════════════════════════════════════════════════════════
// WIDGET UTAMA
// ═══════════════════════════════════════════════════════════════════

class DisplaySettingsGridPage extends StatefulWidget {
  final DisplayConfig config;

  /// true  → dibuka dari splash. Setelah SIMPAN, pushReplacement ke DisplayPage.
  /// false → dibuka dari tombol gear di DisplayPage. Setelah SIMPAN, pop
  ///         membawa config terbaru. Ada tombol back overlay di header.
  final bool isInitialSetup;

  const DisplaySettingsGridPage({
    super.key,
    required this.config,
    this.isInitialSetup = true,
  });

  @override
  State<DisplaySettingsGridPage> createState() =>
      _DisplaySettingsGridPageState();
}

class _DisplaySettingsGridPageState extends State<DisplaySettingsGridPage> {
  late DisplayConfig _cfg;
  bool _saving = false;

  // ── Toggle tanggal Masehi / Hijriah ────────────────────────────
  Timer? _dateToggleTimer;
  bool _showMasehi = true;
  String _tanggalHijriah = '';

  static const _namaHari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    "Jum'at",
    'Sabtu',
    'Minggu',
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

  String get _tanggalMasehi {
    final now = DateTime.now();
    return '${_namaHari[now.weekday - 1]}, ${now.day} '
        '${_namaBulan[now.month - 1]} ${now.year}';
  }

  // ── Lifecycle ───────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _cfg = widget.config;

    _dateToggleTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) {
        if (mounted) setState(() => _showMasehi = !_showMasehi);
      },
    );

    WidgetsBinding.instance
        .addPostFrameCallback((_) => _hitungTanggalHijriah());
    RemoteConfigServer.instance.versiKonfigurasi.addListener(_onUbahDariHp);
  }

  @override
  void dispose() {
    RemoteConfigServer.instance.versiKonfigurasi.removeListener(_onUbahDariHp);
    _dateToggleTimer?.cancel();
    super.dispose();
  }

  // ── Hitung tanggal Hijriah ──────────────────────────────────────

  void _hitungTanggalHijriah() {
    final settings = context.read<SettingsProvider>();
    final now = DateTime.now();
    final cs = CalendarService();

    final raw = settings.kalenderKey == 'turki'
        ? cs.serviceKalenderHijriahTURKI(now.day, now.month, now.year)
        : cs.serviceKalenderHijriahMABIMS(now.day, now.month, now.year);

    final parts = raw.split('|');
    final hijri = parts.length > 1 ? parts[1].trim() : raw.trim();
    final hari = _namaHari[now.weekday - 1];

    if (!mounted) return;
    setState(() => _tanggalHijriah = '$hari, $hijri');
  }

  /// Pengaturan diubah dari HP saat halaman ini terbuka: ambil versi
  /// terbaru supaya tombol Simpan di TV tidak menimpanya dengan data lama.
  Future<void> _onUbahDariHp() async {
    final cfg = await DisplayPrefs.load();
    if (!mounted) return;
    setState(() => _cfg = cfg);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Pengaturan diperbarui dari HP'),
      duration: Duration(seconds: 2),
    ));
  }

  // ── Navigasi ke halaman kategori ───────────────────────────────

  Future<void> _openCategory(Widget Function(DisplayConfig) builder) async {
    final result = await Navigator.push<DisplayConfig>(
      context,
      MaterialPageRoute(builder: (_) => builder(_cfg)),
    );
    if (result != null && mounted) setState(() => _cfg = result);
  }

  // ── Simpan ─────────────────────────────────────────────────────

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await Future.wait([
        DisplayPrefs.save(_cfg),
        context.read<SettingsProvider>().saveAll(),
      ]);
      if (!mounted) return;

      if (widget.isInitialSetup) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DisplayPage()),
        );
      } else {
        Navigator.pop(context, _cfg);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Daftar kategori ─────────────────────────────────────────────

  List<_GridCategory> get _categories => [
        _GridCategory(
          label: 'Tampilan',
          description: 'Orientasi layar, background, dan tema warna',
          icon: Icons.palette_outlined,
          onTap: () => _openCategory((cfg) => DisplayTampilanPage(config: cfg)),
        ),
        _GridCategory(
          label: 'Konten',
          description: 'Panel info, durasi slide, dan panel konten',
          icon: Icons.widgets_outlined,
          onTap: () => _openCategory((cfg) => DisplayKontenPage(config: cfg)),
        ),
        _GridCategory(
          label: 'Teks Berjalan',
          description: 'Pengumuman berjalan di bagian bawah layar',
          icon: Icons.text_fields,
          onTap: () =>
              _openCategory((cfg) => DisplayRunningTextPage(config: cfg)),
        ),
        _GridCategory(
          label: 'Imam & Khatib',
          description: 'Petugas Jumat dan imam salat lima waktu',
          icon: Icons.record_voice_over_outlined,
          onTap: () => _openCategory((cfg) => DisplayPetugasPage(config: cfg)),
        ),
        _GridCategory(
          label: 'Lokasi',
          description: 'Koordinat, zona waktu, dan elevasi masjid',
          icon: Icons.location_on_outlined,
          onTap: () => _openCategory((cfg) => DisplayLokasiPage(config: cfg)),
        ),
        _GridCategory(
          label: 'Salat',
          description: 'Versi waktu Salat, ihtiyath, kalender & kiblat',
          icon: Icons.tune_outlined,
          onTap: () => _openCategory((cfg) => DisplaySalatPage(config: cfg)),
        ),
        _GridCategory(
          label: 'Atur dari HP',
          description: 'Ubah pengaturan lewat browser HP di Wi-Fi yang sama',
          icon: Icons.phonelink_setup_outlined,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DisplayRemotePage()),
          ),
        ),
      ];

  // ── Build ───────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _brandCream,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _buildHeroHeader(),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Satu kelompok berbingkai emas tipis, bukan lima kartu
                  // terpisah — lebih tenang dan mudah dipindai.
                  // Material (bukan Container berwarna) supaya ripple &
                  // highlight fokus remote dari InkWell terlihat.
                  Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side:
                          BorderSide(color: _brandGold.withValues(alpha: 0.35)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(children: [
                      for (final (i, c) in _categories.indexed) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            thickness: 1,
                            indent: 68,
                            color: _brandGold.withValues(alpha: 0.18),
                          ),
                        _CategoryListTile(category: c),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 20),
                  _buildSaveButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Hero header ─────────────────────────────────────────────────

  Widget _buildHeroHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_brandGreenDark, _brandGreen, _brandGreenLight],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: Stack(
          children: [
            // Pola islami tipis
            Positioned.fill(
              child: Opacity(
                opacity: 0.08,
                child: Image.asset(
                  'assets/images/islamic_pattern.png',
                  repeat: ImageRepeat.repeat,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
            // Aksen lingkaran dekoratif kanan atas
            Positioned(
              top: -40,
              right: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _brandGold.withValues(alpha: 0.08),
                ),
              ),
            ),
            // Aksen lingkaran dekoratif kiri bawah
            Positioned(
              bottom: -50,
              left: -20,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    // Tombol back (hanya saat dibuka dari gear) sebaris dengan
                    // tanggal, bukan overlay, supaya tidak menumpuk teksnya.
                    Row(children: [
                      if (!widget.isInitialSetup) ...[
                        _buildBackButton(),
                        const SizedBox(width: 10),
                      ],
                      // Toggle tanggal Masehi / Hijriah
                      Expanded(
                          child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 600),
                        layoutBuilder: (currentChild, previousChildren) =>
                            Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            ...previousChildren,
                            if (currentChild != null) currentChild,
                          ],
                        ),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.3),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Text(
                          _showMasehi
                              ? _tanggalMasehi
                              : (_tanggalHijriah.isEmpty
                                  ? _tanggalMasehi
                                  : _tanggalHijriah),
                          key: ValueKey(_showMasehi),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      )),
                    ]),
                    const SizedBox(height: 22),
                    // Logo + nama + tagline + lokasi
                    Center(
                      child: Column(
                        children: [
                          _AppLogo(),
                          const SizedBox(height: 14),
                          RichText(
                            text: const TextSpan(
                              style: TextStyle(height: 1.0),
                              children: [
                                TextSpan(
                                  text: 'el-',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 34,
                                    fontWeight: FontWeight.w700,
                                    color: _brandGold,
                                    letterSpacing: 1,
                                  ),
                                ),
                                TextSpan(
                                  text: 'Zaman',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 34,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Smart and Modern Islamic Timekeeping',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 15,
                              color: Colors.white.withValues(alpha: 0.85),
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildLocationRow(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Baris lokasi & koordinat ────────────────────────────────────

  Widget _buildLocationRow() {
    final loc = context.watch<LocationProvider>();
    final mf = MathFunction();
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_on_outlined, color: _brandGold, size: 16),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                loc.locationName,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            '${mf.dddms2(loc.latitude, optResult: "LULS", sdp: 2)} | '
            '${mf.dddms2(loc.longitude, optResult: "BBBT", sdp: 2)} | '
            '${loc.elevation.toStringAsFixed(0)} Mdpl',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ),
      ],
    );
  }

  // ── Tombol back overlay (pojok kiri atas, hanya saat dari gear) ──

  Widget _buildBackButton() {
    return Material(
      color: Colors.black.withValues(alpha: 0.25),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => Navigator.pop(context),
        child: const Padding(
          padding: EdgeInsets.all(6),
          child: Icon(Icons.arrow_back, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  // ── Tombol SIMPAN di bawah daftar ──────────────────────────────

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _saving ? null : _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: _brandGreenDark,
          foregroundColor: _brandCream,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: _brandGold, width: 1),
          ),
        ),
        child: _saving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, color: _brandGold),
              )
            : const Text(
                'Simpan pengaturan',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                  letterSpacing: 0.3,
                ),
              ),
      ),
    );
  }
} // end _DisplaySettingsGridPageState

// ═══════════════════════════════════════════════════════════════════
// LOGO
// ═══════════════════════════════════════════════════════════════════

class _AppLogo extends StatelessWidget {
  const _AppLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 70,
      height: 70,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 18,
              spreadRadius: 1),
        ],
        border: Border.all(color: _brandGold.withValues(alpha: 0.6), width: 2),
      ),
      child: Image.asset(
        'assets/images/el_zaman_logo.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.mosque_rounded, color: _brandGreen, size: 40),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// MODEL KATEGORI
// ═══════════════════════════════════════════════════════════════════

class _GridCategory {
  final String label;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  _GridCategory({
    required this.label,
    required this.description,
    required this.icon,
    required this.onTap,
  });
}

// ═══════════════════════════════════════════════════════════════════
// LIST TILE KATEGORI
// ═══════════════════════════════════════════════════════════════════

class _CategoryListTile extends StatelessWidget {
  final _GridCategory category;
  const _CategoryListTile({required this.category});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: category.onTap,
      focusColor: _brandGold.withValues(alpha: 0.28),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            // Ikon seragam: lingkaran zamrud dengan ikon emas.
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _brandGreenDark,
                border: Border.all(
                    color: _brandGold.withValues(alpha: 0.6), width: 1),
              ),
              child: Icon(category.icon, color: _brandGold, size: 19),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    category.label,
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: _brandGreenDark,
                    ),
                  ),
                  Text(
                    category.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: _brandGreenDark.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded,
                color: _brandGold.withValues(alpha: 0.8), size: 22),
          ],
        ),
      ),
    );
  }
}
