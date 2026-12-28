import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'display/display_settings_grid.dart';
import 'display/services/display_prefs.dart';
import 'display/display_page.dart';
import '../utils/device_profile.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  // ── Timing ────────────────────────────────────────────
  static const _kInitialDelay = Duration(milliseconds: 300);
  static const _kTaglineDelay = Duration(milliseconds: 800);
  static const _kHoldDuration = Duration(milliseconds: 2500);
  static const _kLogoDuration = Duration(milliseconds: 1000);
  static const _kTaglineDuration = Duration(milliseconds: 700);
  static const _kExitDuration = Duration(milliseconds: 400);

  // ── Controllers ───────────────────────────────────────
  late final AnimationController _logoController;
  late final AnimationController _taglineController;
  late final AnimationController _exitController;

  // ── Animations ────────────────────────────────────────
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _exitOpacity;

  // ─── LIFECYCLE ────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _startSequence();
  }

  @override
  void dispose() {
    _logoController.dispose();
    _taglineController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  // ─── SETUP ────────────────────────────────────────────

  void _initAnimations() {
    _logoController = AnimationController(
      vsync: this,
      duration: _kLogoDuration,
    );
    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );

    _taglineController = AnimationController(
      vsync: this,
      duration: _kTaglineDuration,
    );
    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _taglineController, curve: Curves.easeIn),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _taglineController,
        curve: Curves.easeOutCubic,
      ),
    );

    _exitController = AnimationController(
      vsync: this,
      duration: _kExitDuration,
    );
    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeOut),
    );
  }

  Future<void> _startSequence() async {
    try {
      // ── Muat config display lebih dulu (di-await paralel dengan ──
      // animasi splash, supaya tidak menambah waktu tunggu). Kalau
      // belum pernah disimpan sebelumnya, DisplayPrefs.load() akan
      // mengembalikan config default.
      final configFuture = DisplayPrefs.load();

      await Future.delayed(_kInitialDelay);
      if (!mounted) return;
      _logoController.forward();

      await Future.delayed(_kTaglineDelay);
      if (!mounted) return;
      _taglineController.forward();

      await Future.delayed(_kHoldDuration);
      if (!mounted) return;
      await _exitController.forward().orCancel;

      final config = await configFuture;
      // Mode kiosk TV: bila setup awal sudah pernah disimpan, langsung ke
      // layar display (pengaturan tetap bisa dibuka dengan tombol OK/Menu).
      final langsungDisplay =
          DeviceProfile.isTv && await DisplayPrefs.hasSaved();
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => langsungDisplay
              ? const DisplayPage()
              : DisplaySettingsGridPage(config: config),
          transitionDuration: _kExitDuration,
          transitionsBuilder: (_, animation, __, child) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: child,
            ),
          ),
        ),
      );
    } on TickerCanceled {
      // Widget di-dispose sebelum animasi selesai — diabaikan
    }
  }

  // ─── BUILD ────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Directionality(
      // ✅ PAKSA LTR
      textDirection: TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppTheme.white,
        body: FadeTransition(
          opacity: _exitOpacity,
          child: SafeArea(
            child: Column(
              children: [
                Expanded(child: Center(child: _buildLogoSection())),
                _buildBottomTagline(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _logoController,
          builder: (_, child) => Opacity(
            opacity: _logoOpacity.value,
            child: Transform.scale(scale: _logoScale.value, child: child),
          ),
          child: Image.asset(
            'assets/images/el_zaman_logo.png',
            width: 70,
            height: 70,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 16),
        FadeTransition(
          opacity: _taglineOpacity,
          child: SlideTransition(
            position: _taglineSlide,
            child: const _AppNameText(),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomTagline() {
    return FadeTransition(
      opacity: _taglineOpacity,
      child: SlideTransition(
        position: _taglineSlide,
        child: const Padding(
          padding: EdgeInsets.only(bottom: 48),
          child: _DhrTagline(),
        ),
      ),
    );
  }
}

// ─── Static Widgets ───────────────────────────────────────────────────────────

class _AppNameText extends StatelessWidget {
  const _AppNameText();

  @override
  Widget build(BuildContext context) {
    return const Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'el-',
            style: TextStyle(
              fontFamily: 'ElMessiri',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFFB8960C),
              letterSpacing: 4,
            ),
          ),
          TextSpan(
            text: 'Zaman',
            style: TextStyle(
              fontFamily: 'ElMessiri',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2E7D32),
              letterSpacing: 4,
            ),
          ),
        ],
      ),
    );
  }
}

class _DhrTagline extends StatelessWidget {
  const _DhrTagline();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo_dhr_persis.png',
          width: 48,
          height: 48,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'DEWAN HISAB DAN RUKYAT',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'PP Persatuan Islam',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
