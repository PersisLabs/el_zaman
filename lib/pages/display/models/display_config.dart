// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/models/display_config.dart
// DESKRIPSI: Model konfigurasi Display Mode
// ═══════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'package:flutter/material.dart';

import 'petugas.dart';

export 'petugas.dart';

// ─── Enum ─────────────────────────────────────────────────────────

/// Urutan disimpan sebagai index — tema baru selalu ditambah di AKHIR.
enum DisplayThemeMode {
  darkMasjid,
  greenPersis,
  navyIslamic,
  purpleRoyal,

  /// Tema terang: pita gading bertinta hijau tua di atas foto/latar
  /// terang — paling mudah dibaca di ruangan masjid yang terang.
  terang,
}

/// Urutan disimpan sebagai index — tambah di akhir.
/// `fotoBawaan` = salah satu foto masjid yang dibawa aplikasi
/// ([LatarBawaan]); `photoMasjid` = foto pilihan pengguna sendiri.
enum DisplayBackground { solidTheme, photoMasjid, fotoBawaan }

/// Foto latar bawaan aplikasi (assets/images/latar/). Kredit foto:
/// docs/KREDIT_FOTO.md. `id` disimpan di config — jangan diubah.
enum LatarBawaan {
  menara('masjid_menara', 'Menara Kembar'),
  kubahEmas('masjid_kubah_emas', 'Kubah Emas'),
  tropis('masjid_tropis', 'Masjid Tropis');

  final String id;
  final String label;
  const LatarBawaan(this.id, this.label);

  String get asset => 'assets/images/latar/$id.jpg';

  static LatarBawaan dariId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => menara);
}

enum DisplayOrientation { landscape, portrait }

enum RunningTextSpeed { lambat, normal, cepat }

enum DisplayLayoutTemplate { klasik, sidebarJam }

/// Margin aman (overscan) layar display di Android TV. TV lama memotong
/// tepi gambar sekitar 5%. Urutan disimpan sebagai index — tambah di akhir.
enum TvOverscan { tanpa, kecil, standar }

extension TvOverscanExt on TvOverscan {
  /// Fraksi lebar/tinggi layar yang dikosongkan di setiap sisi.
  double get fraction => switch (this) {
        TvOverscan.tanpa => 0,
        TvOverscan.kecil => 0.025,
        TvOverscan.standar => 0.05,
      };

  String get label => switch (this) {
        TvOverscan.tanpa => 'Tanpa',
        TvOverscan.kecil => 'Kecil (2,5%)',
        TvOverscan.standar => 'Standar (5%)',
      };
}

extension DisplayLayoutTemplateExt on DisplayLayoutTemplate {
  String get label => switch (this) {
        DisplayLayoutTemplate.klasik => 'Minimalis',
        DisplayLayoutTemplate.sidebarJam => 'Sidebar & Jam Analog',
      };
}

/// Jenis konten pada panel slide (kata mutiara / hadits / quran, video,
/// berita, gambar).
/// PENTING: `gambar` ditaruh di AKHIR enum (bukan disisipkan di tengah)
/// supaya index `berita` (dipakai untuk serialisasi toJson/fromJson)
/// tidak bergeser dan merusak data lama yang sudah tersimpan.
enum ContentSlideType { teks, video, berita, gambar, petugas }

// ─── Extensions ───────────────────────────────────────────────────

extension DisplayThemeModeExt on DisplayThemeMode {
  String get label => switch (this) {
        DisplayThemeMode.darkMasjid => 'Dark Masjid',
        DisplayThemeMode.greenPersis => 'Green PERSIS',
        DisplayThemeMode.navyIslamic => 'Navy Islamic',
        DisplayThemeMode.purpleRoyal => 'Purple Royal',
        DisplayThemeMode.terang => 'Terang (Gading)',
      };

  /// Tema terang memakai tinta gelap di atas pita gading.
  bool get isLight => this == DisplayThemeMode.terang;

  // ── Palet "iluminasi mushaf": latar tinta pekat per tema, aksen ──
  // tiap tema dipertahankan tapi dihaluskan agar serasi dengan emas
  // daun (Iluminasi.gold).
  Color get background => switch (this) {
        DisplayThemeMode.darkMasjid => const Color(0xFF0D0C0A),
        DisplayThemeMode.greenPersis => const Color(0xFF0B2B1F),
        DisplayThemeMode.navyIslamic => const Color(0xFF0A1530),
        DisplayThemeMode.purpleRoyal => const Color(0xFF1C1236),
        DisplayThemeMode.terang => const Color(0xFFF3EDDD),
      };

  /// Cahaya lembut di bagian atas layar (lampu mihrab).
  Color get glow => switch (this) {
        DisplayThemeMode.darkMasjid => const Color(0xFF2A2214),
        DisplayThemeMode.greenPersis => const Color(0xFF1C4D36),
        DisplayThemeMode.navyIslamic => const Color(0xFF1A2E5C),
        DisplayThemeMode.purpleRoyal => const Color(0xFF3A2766),
        DisplayThemeMode.terang => const Color(0xFFFFFDF6),
      };

  Color get surface => switch (this) {
        DisplayThemeMode.darkMasjid => const Color(0xFF171511),
        DisplayThemeMode.greenPersis => const Color(0xFF113A2A),
        DisplayThemeMode.navyIslamic => const Color(0xFF111F42),
        DisplayThemeMode.purpleRoyal => const Color(0xFF281A4A),
        DisplayThemeMode.terang => const Color(0xFFFBF7EC),
      };

  Color get card => switch (this) {
        DisplayThemeMode.darkMasjid => const Color(0xFF1F1C16),
        DisplayThemeMode.greenPersis => const Color(0xFF164632),
        DisplayThemeMode.navyIslamic => const Color(0xFF16284F),
        DisplayThemeMode.purpleRoyal => const Color(0xFF33225C),
        DisplayThemeMode.terang => const Color(0xFFFFFFFF),
      };

  Color get salatBarBg => switch (this) {
        DisplayThemeMode.darkMasjid => const Color(0xFF090807),
        DisplayThemeMode.greenPersis => const Color(0xFF071F16),
        DisplayThemeMode.navyIslamic => const Color(0xFF070F24),
        DisplayThemeMode.purpleRoyal => const Color(0xFF130C27),
        DisplayThemeMode.terang => const Color(0xFFFBF7EC),
      };

  // Warna highlight waktu aktif per tema
  Color get activeColor => switch (this) {
        DisplayThemeMode.darkMasjid => const Color(0xFFE8CF8A),
        DisplayThemeMode.greenPersis => const Color(0xFFE8CF8A),
        DisplayThemeMode.navyIslamic => const Color(0xFF9CC7EC),
        DisplayThemeMode.purpleRoyal => const Color(0xFFD9BCE6),
        DisplayThemeMode.terang => const Color(0xFFC9A54C),
      };

  static const Color gold = Color(0xFFC9A54C);
  static const Color white = Colors.white;
  static const Color white70 = Color(0xB3FFFFFF);
  static const Color white54 = Color(0x8AFFFFFF);
  static const Color white30 = Color(0x4DFFFFFF);
}

extension ContentSlideTypeExt on ContentSlideType {
  String get label => switch (this) {
        ContentSlideType.teks => 'Kata Mutiara / Hadits / Qur\'an',
        ContentSlideType.video => 'Video (URL)',
        ContentSlideType.berita => 'Berita PERSIS (Otomatis)',
        ContentSlideType.gambar => 'Gambar',
        ContentSlideType.petugas => 'Petugas Salat (Otomatis)',
      };

  IconData get icon => switch (this) {
        ContentSlideType.teks => Icons.format_quote_outlined,
        ContentSlideType.video => Icons.smart_display_outlined,
        ContentSlideType.berita => Icons.newspaper_outlined,
        ContentSlideType.gambar => Icons.image_outlined,
        ContentSlideType.petugas => Icons.record_voice_over_outlined,
      };
}

// ─── Running Text Item ────────────────────────────────────────────

class RunningTextItem {
  final String id;
  final String teks;
  final bool aktif;

  const RunningTextItem({
    required this.id,
    required this.teks,
    this.aktif = true,
  });

  RunningTextItem copyWith({String? teks, bool? aktif}) => RunningTextItem(
        id: id,
        teks: teks ?? this.teks,
        aktif: aktif ?? this.aktif,
      );

  Map<String, dynamic> toJson() => {'id': id, 'teks': teks, 'aktif': aktif};

  factory RunningTextItem.fromJson(Map<String, dynamic> j) => RunningTextItem(
        id: j['id'] as String,
        teks: j['teks'] as String,
        aktif: j['aktif'] as bool? ?? true,
      );
}

// ─── Content Slide Item (Kata Mutiara / Video / Berita / Gambar) ──

/// Item konten untuk panel slide di area kosong display.
/// - [ContentSlideType.teks]   → pakai [teks] & opsional [sumber] (mis. "QS. Al-Baqarah: 2")
/// - [ContentSlideType.video]  → pakai [videoUrl] (YouTube atau link video langsung)
/// - [ContentSlideType.berita] → otomatis diisi ulang setiap hari oleh app
///   (screenshot WebView dari persis.or.id), [judulBerita] & [tanggalCapture]
///   hanya cache tampilan terakhir, bukan sumber kebenaran utama.
/// - [ContentSlideType.gambar] → pakai [imagePath] (path file lokal hasil
///   ImagePicker dari galeri), durasi tampil terpisah lewat
///   [imageDurationSeconds] (pola sama seperti video).
class ContentSlideItem {
  final String id;
  final ContentSlideType type;
  final bool aktif;

  // Untuk type == teks
  final String? teks;
  final String? sumber; // contoh: "HR. Bukhari", "QS. Al-Baqarah: 2"

  // Untuk type == video
  final String? videoUrl;
  final String? judulVideo;

  /// Durasi tampil video ini di carousel, dalam detik.
  /// Berbeda dari [DisplayConfig.slideDurationSeconds] (yang dipakai untuk
  /// slide teks & berita) — video butuh durasi lebih lama dan diatur per
  /// item, bukan global. Default 600 detik (10 menit).
  final int videoDurationSeconds;

  // Untuk type == berita (di-generate otomatis, item ini biasanya tunggal/singleton)
  final String? judulBerita;
  final String? screenshotPath; // path file PNG hasil capture WebView
  final DateTime? tanggalCapture;

  // Untuk type == gambar
  final String? imagePath; // path file lokal hasil ImagePicker dari galeri

  /// Durasi tampil gambar ini di carousel, dalam detik. Pola sama seperti
  /// [videoDurationSeconds]. Default 600 detik (10 menit).
  final int imageDurationSeconds;

  const ContentSlideItem({
    required this.id,
    required this.type,
    this.aktif = true,
    this.teks,
    this.sumber,
    this.videoUrl,
    this.judulVideo,
    this.videoDurationSeconds = 600,
    this.judulBerita,
    this.screenshotPath,
    this.tanggalCapture,
    this.imagePath,
    this.imageDurationSeconds = 600,
  });

  ContentSlideItem copyWith({
    bool? aktif,
    String? teks,
    String? sumber,
    String? videoUrl,
    String? judulVideo,
    int? videoDurationSeconds,
    String? judulBerita,
    String? screenshotPath,
    DateTime? tanggalCapture,
    String? imagePath,
    int? imageDurationSeconds,
  }) =>
      ContentSlideItem(
        id: id,
        type: type,
        aktif: aktif ?? this.aktif,
        teks: teks ?? this.teks,
        sumber: sumber ?? this.sumber,
        videoUrl: videoUrl ?? this.videoUrl,
        judulVideo: judulVideo ?? this.judulVideo,
        videoDurationSeconds: videoDurationSeconds ?? this.videoDurationSeconds,
        judulBerita: judulBerita ?? this.judulBerita,
        screenshotPath: screenshotPath ?? this.screenshotPath,
        tanggalCapture: tanggalCapture ?? this.tanggalCapture,
        imagePath: imagePath ?? this.imagePath,
        imageDurationSeconds: imageDurationSeconds ?? this.imageDurationSeconds,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.index,
        'aktif': aktif,
        'teks': teks,
        'sumber': sumber,
        'videoUrl': videoUrl,
        'judulVideo': judulVideo,
        'videoDurationSeconds': videoDurationSeconds,
        'judulBerita': judulBerita,
        'screenshotPath': screenshotPath,
        'tanggalCapture': tanggalCapture?.toIso8601String(),
        'imagePath': imagePath,
        'imageDurationSeconds': imageDurationSeconds,
      };

  factory ContentSlideItem.fromJson(Map<String, dynamic> j) => ContentSlideItem(
        id: j['id'] as String,
        type: ContentSlideType.values[j['type'] as int? ?? 0],
        aktif: j['aktif'] as bool? ?? true,
        teks: j['teks'] as String?,
        sumber: j['sumber'] as String?,
        videoUrl: j['videoUrl'] as String?,
        judulVideo: j['judulVideo'] as String?,
        videoDurationSeconds: j['videoDurationSeconds'] as int? ?? 600,
        judulBerita: j['judulBerita'] as String?,
        screenshotPath: j['screenshotPath'] as String?,
        tanggalCapture: j['tanggalCapture'] != null
            ? DateTime.tryParse(j['tanggalCapture'] as String)
            : null,
        imagePath: j['imagePath'] as String?,
        imageDurationSeconds: j['imageDurationSeconds'] as int? ?? 600,
      );
}

// ─── Display Config ───────────────────────────────────────────────

class DisplayConfig {
  // Tampilan
  final String namaMasjid;
  final DisplayThemeMode theme;
  final DisplayBackground background;
  final DisplayOrientation orientation;
  final String? backgroundImagePath; // path foto lokal
  final LatarBawaan latarBawaan; // dipakai bila background = fotoBawaan

  // Petugas salat (imam & khatib)
  final bool petugasAktif; // tampilkan di layar
  final List<PetugasJumat> jadwalJumat;
  final Map<String, String> imamRawatib; // nama salat → nama imam

  // Konten panel
  final bool showBayanganKiblat;
  final bool showRashdulQiblat;
  final bool showRealtimeSunMoon;
  final bool showGerhana;
  final int slideDurationSeconds; // 5, 10, 15

  // Running text
  final bool runningTextAktif;
  final List<RunningTextItem> runningTextItems;
  final RunningTextSpeed runningTextSpeed;
  final TvOverscan tvOverscan;
  final Color runningTextColor;
  final Color runningTextBgColor;
  final DisplayLayoutTemplate layoutTemplate;

  // Panel Konten Tambahan (kata mutiara/hadits/quran, video, berita persis.or.id, gambar)
  final bool contentSlideAktif;
  final List<ContentSlideItem> contentSlideItems;
  final bool
      contentSlideBeritaAktif; // toggle khusus untuk fitur berita otomatis

  // Jadwal salat
  final bool showSyuruk;
  final bool showDuha;
  final bool showAkhirIsya;

  // ── Countdown Iqamah & Khutbah Jumat ──────────────────────────
  final bool iqamahCountdownAktif;

  /// Menit dari azan → iqamah, per nama waktu salat wajib.
  /// Key: 'Subuh', 'Zuhur', 'Asar', 'Magrib', 'Isya'
  final Map<String, int> iqamahCountdownMenit;

  final bool jumatCountdownAktif;

  /// Menit dari azan Jumat → mulai salat Jumat (durasi khutbah).
  /// Menggantikan iqamahCountdownMenit['Zuhur'] khusus di hari Jumat.
  final int jumatCountdownMenit;

  /// Jendela waktu azan (menit) sebelum layar pindah ke fullscreen
  /// countdown iqamah/khutbah Jumat. Selama menit ini, tampilan masih
  /// normal (salat bar, badge "Menjelang...", dst) — memberi waktu
  /// untuk azan berkumandang dulu sebelum countdown muncul.
  final int azanDelayMenit;

  // ── Suara azan dari layar display (TV) ────────────────────────
  /// Putar suara azan otomatis saat masuk waktu salat wajib.
  final bool azanSuaraAktif;

  /// Volume suara azan & tanda iqamah, 0–100 (persen).
  final int azanVolume;

  /// Waktu salat mana saja yang diazankan. Key: 'Subuh', 'Zuhur',
  /// 'Asar', 'Magrib', 'Isya'. Key yang tidak ada dianggap aktif.
  final Map<String, bool> azanSuaraWaktu;

  /// Bunyi tanda singkat saat hitung mundur iqamah / Jumat selesai.
  final bool iqamahBeepAktif;

  /// Berkas audio azan kustom (diunggah dari HP). null → suara bawaan.
  final String? azanAudioPath;

  /// Berkas audio khusus azan Subuh. null → pakai [azanAudioPath].
  final String? azanSubuhAudioPath;

  /// Berkas audio yang dipakai untuk azan waktu [nama].
  String? audioAzanUntuk(String nama) =>
      (nama == 'Subuh' ? azanSubuhAudioPath : null) ?? azanAudioPath;

  static const Map<String, bool> defaultAzanSuaraWaktu = {
    'Subuh': true,
    'Zuhur': true,
    'Asar': true,
    'Magrib': true,
    'Isya': true,
  };

  /// true bila waktu [nama] perlu diazankan dengan suara.
  bool azanBersuaraUntuk(String nama) =>
      azanSuaraAktif && (azanSuaraWaktu[nama] ?? true);

  static const Map<String, int> defaultIqamahMenit = {
    'Subuh': 10,
    'Zuhur': 5,
    'Asar': 5,
    'Magrib': 5,
    'Isya': 5,
  };

  const DisplayConfig({
    this.namaMasjid = 'Masjid',
    this.theme = DisplayThemeMode.terang,
    this.background = DisplayBackground.fotoBawaan,
    this.latarBawaan = LatarBawaan.menara,
    this.petugasAktif = true,
    this.jadwalJumat = const [],
    this.imamRawatib = const {},
    this.orientation = DisplayOrientation.landscape,
    this.backgroundImagePath,
    this.showBayanganKiblat = true,
    this.showRashdulQiblat = true,
    this.showRealtimeSunMoon = true,
    this.showGerhana = true,
    this.slideDurationSeconds = 8,
    this.runningTextAktif = true,
    this.runningTextItems = const [],
    this.runningTextSpeed = RunningTextSpeed.normal,
    this.tvOverscan = TvOverscan.kecil,
    this.runningTextColor = Colors.white,
    this.runningTextBgColor = const Color(0xFF0D3B1F),
    this.layoutTemplate = DisplayLayoutTemplate.klasik,
    this.contentSlideAktif = true,
    this.contentSlideItems = const [],
    this.contentSlideBeritaAktif = true,
    this.showSyuruk = true,
    this.showDuha = true,
    this.showAkhirIsya = true,
    this.iqamahCountdownAktif = true,
    this.iqamahCountdownMenit = defaultIqamahMenit,
    this.jumatCountdownAktif = true,
    this.jumatCountdownMenit = 30,
    this.azanDelayMenit = 5,
    this.azanSuaraAktif = true,
    this.azanVolume = 100,
    this.azanSuaraWaktu = defaultAzanSuaraWaktu,
    this.iqamahBeepAktif = true,
    this.azanAudioPath,
    this.azanSubuhAudioPath,
  });

  DisplayConfig copyWith({
    String? namaMasjid,
    DisplayThemeMode? theme,
    DisplayBackground? background,
    DisplayOrientation? orientation,
    String? backgroundImagePath,
    LatarBawaan? latarBawaan,
    bool? petugasAktif,
    List<PetugasJumat>? jadwalJumat,
    Map<String, String>? imamRawatib,
    bool? showBayanganKiblat,
    bool? showRashdulQiblat,
    bool? showRealtimeSunMoon,
    bool? showGerhana,
    int? slideDurationSeconds,
    bool? runningTextAktif,
    List<RunningTextItem>? runningTextItems,
    RunningTextSpeed? runningTextSpeed,
    TvOverscan? tvOverscan,
    Color? runningTextColor,
    Color? runningTextBgColor,
    DisplayLayoutTemplate? layoutTemplate,
    bool? contentSlideAktif,
    List<ContentSlideItem>? contentSlideItems,
    bool? contentSlideBeritaAktif,
    bool? showSyuruk,
    bool? showDuha,
    bool? showAkhirIsya,
    bool? iqamahCountdownAktif,
    Map<String, int>? iqamahCountdownMenit,
    bool? jumatCountdownAktif,
    int? jumatCountdownMenit,
    int? azanDelayMenit,
    bool? azanSuaraAktif,
    int? azanVolume,
    Map<String, bool>? azanSuaraWaktu,
    bool? iqamahBeepAktif,
    String? azanAudioPath,
    String? azanSubuhAudioPath,
    bool hapusAzanAudio = false,
    bool hapusAzanSubuhAudio = false,
  }) =>
      DisplayConfig(
        namaMasjid: namaMasjid ?? this.namaMasjid,
        theme: theme ?? this.theme,
        background: background ?? this.background,
        orientation: orientation ?? this.orientation,
        backgroundImagePath: backgroundImagePath ?? this.backgroundImagePath,
        latarBawaan: latarBawaan ?? this.latarBawaan,
        petugasAktif: petugasAktif ?? this.petugasAktif,
        jadwalJumat: jadwalJumat ?? this.jadwalJumat,
        imamRawatib: imamRawatib ?? this.imamRawatib,
        showBayanganKiblat: showBayanganKiblat ?? this.showBayanganKiblat,
        showRashdulQiblat: showRashdulQiblat ?? this.showRashdulQiblat,
        showRealtimeSunMoon: showRealtimeSunMoon ?? this.showRealtimeSunMoon,
        showGerhana: showGerhana ?? this.showGerhana,
        slideDurationSeconds: slideDurationSeconds ?? this.slideDurationSeconds,
        runningTextAktif: runningTextAktif ?? this.runningTextAktif,
        runningTextItems: runningTextItems ?? this.runningTextItems,
        runningTextSpeed: runningTextSpeed ?? this.runningTextSpeed,
        tvOverscan: tvOverscan ?? this.tvOverscan,
        runningTextColor: runningTextColor ?? this.runningTextColor,
        runningTextBgColor: runningTextBgColor ?? this.runningTextBgColor,
        layoutTemplate: layoutTemplate ?? this.layoutTemplate,
        contentSlideAktif: contentSlideAktif ?? this.contentSlideAktif,
        contentSlideItems: contentSlideItems ?? this.contentSlideItems,
        contentSlideBeritaAktif:
            contentSlideBeritaAktif ?? this.contentSlideBeritaAktif,
        showSyuruk: showSyuruk ?? this.showSyuruk,
        showDuha: showDuha ?? this.showDuha,
        showAkhirIsya: showAkhirIsya ?? this.showAkhirIsya,
        iqamahCountdownAktif: iqamahCountdownAktif ?? this.iqamahCountdownAktif,
        iqamahCountdownMenit: iqamahCountdownMenit ?? this.iqamahCountdownMenit,
        jumatCountdownAktif: jumatCountdownAktif ?? this.jumatCountdownAktif,
        jumatCountdownMenit: jumatCountdownMenit ?? this.jumatCountdownMenit,
        azanDelayMenit: azanDelayMenit ?? this.azanDelayMenit,
        azanSuaraAktif: azanSuaraAktif ?? this.azanSuaraAktif,
        azanVolume: azanVolume ?? this.azanVolume,
        azanSuaraWaktu: azanSuaraWaktu ?? this.azanSuaraWaktu,
        iqamahBeepAktif: iqamahBeepAktif ?? this.iqamahBeepAktif,
        azanAudioPath:
            hapusAzanAudio ? null : (azanAudioPath ?? this.azanAudioPath),
        azanSubuhAudioPath: hapusAzanSubuhAudio
            ? null
            : (azanSubuhAudioPath ?? this.azanSubuhAudioPath),
      );

  Map<String, dynamic> toJson() => {
        'namaMasjid': namaMasjid,
        'theme': theme.index,
        'background': background.index,
        'orientation': orientation.index,
        'backgroundImagePath': backgroundImagePath,
        'latarBawaan': latarBawaan.id,
        'petugasAktif': petugasAktif,
        'jadwalJumat': jadwalJumat.map((e) => e.toJson()).toList(),
        'imamRawatib': imamRawatib,
        'showBayanganKiblat': showBayanganKiblat,
        'showRashdulQiblat': showRashdulQiblat,
        'showRealtimeSunMoon': showRealtimeSunMoon,
        'showGerhana': showGerhana,
        'slideDurationSeconds': slideDurationSeconds,
        'runningTextAktif': runningTextAktif,
        'runningTextItems': runningTextItems.map((e) => e.toJson()).toList(),
        'runningTextSpeed': runningTextSpeed.index,
        'tvOverscan': tvOverscan.index,
        'runningTextColor': runningTextColor.toARGB32(),
        'runningTextBgColor': runningTextBgColor.toARGB32(),
        'layoutTemplate': layoutTemplate.index,
        'contentSlideAktif': contentSlideAktif,
        'contentSlideItems': contentSlideItems.map((e) => e.toJson()).toList(),
        'contentSlideBeritaAktif': contentSlideBeritaAktif,
        'showSyuruk': showSyuruk,
        'showDuha': showDuha,
        'showAkhirIsya': showAkhirIsya,
        'iqamahCountdownAktif': iqamahCountdownAktif,
        'iqamahCountdownMenit': iqamahCountdownMenit,
        'jumatCountdownAktif': jumatCountdownAktif,
        'jumatCountdownMenit': jumatCountdownMenit,
        'azanDelayMenit': azanDelayMenit,
        'azanSuaraAktif': azanSuaraAktif,
        'azanVolume': azanVolume,
        'azanSuaraWaktu': azanSuaraWaktu,
        'iqamahBeepAktif': iqamahBeepAktif,
        'azanAudioPath': azanAudioPath,
        'azanSubuhAudioPath': azanSubuhAudioPath,
      };

  factory DisplayConfig.fromJson(Map<String, dynamic> j) => DisplayConfig(
        namaMasjid: j['namaMasjid'] as String? ?? 'Masjid',
        theme: DisplayThemeMode.values[j['theme'] as int? ?? 0],
        background: DisplayBackground.values[j['background'] as int? ?? 0],
        orientation: DisplayOrientation.values[j['orientation'] as int? ?? 0],
        backgroundImagePath: j['backgroundImagePath'] as String?,
        latarBawaan: LatarBawaan.dariId(j['latarBawaan'] as String?),
        petugasAktif: j['petugasAktif'] as bool? ?? true,
        jadwalJumat: [
          for (final e in (j['jadwalJumat'] as List<dynamic>? ?? []))
            if (e is Map<String, dynamic>) PetugasJumat.fromJson(e),
        ].whereType<PetugasJumat>().toList()
          ..sort((a, b) => a.tanggal.compareTo(b.tanggal)),
        imamRawatib: {
          for (final MapEntry(:key, :value)
              in ((j['imamRawatib'] as Map?) ?? const {}).entries)
            if (waktuImamRawatib.contains(key) &&
                value is String &&
                value.trim().isNotEmpty)
              key as String: value.trim(),
        },
        showBayanganKiblat: j['showBayanganKiblat'] as bool? ?? true,
        showRashdulQiblat: j['showRashdulQiblat'] as bool? ?? true,
        showRealtimeSunMoon: j['showRealtimeSunMoon'] as bool? ?? true,
        showGerhana: j['showGerhana'] as bool? ?? true,
        slideDurationSeconds: j['slideDurationSeconds'] as int? ?? 8,
        runningTextAktif: j['runningTextAktif'] as bool? ?? true,
        runningTextItems: (j['runningTextItems'] as List<dynamic>? ?? [])
            .map((e) => RunningTextItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        runningTextSpeed:
            RunningTextSpeed.values[j['runningTextSpeed'] as int? ?? 1],
        tvOverscan: TvOverscan.values[((j['tvOverscan'] as int?) ?? 1)
            .clamp(0, TvOverscan.values.length - 1)],
        runningTextColor: Color(j['runningTextColor'] as int? ?? 0xFFFFFFFF),
        runningTextBgColor:
            Color(j['runningTextBgColor'] as int? ?? 0xFF0D3B1F),
        layoutTemplate:
            DisplayLayoutTemplate.values[j['layoutTemplate'] as int? ?? 0],
        contentSlideAktif: j['contentSlideAktif'] as bool? ?? true,
        contentSlideItems: (j['contentSlideItems'] as List<dynamic>? ?? [])
            .map((e) => ContentSlideItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        contentSlideBeritaAktif: j['contentSlideBeritaAktif'] as bool? ?? true,
        showSyuruk: j['showSyuruk'] as bool? ?? true,
        showDuha: j['showDuha'] as bool? ?? true,
        showAkhirIsya: j['showAkhirIsya'] as bool? ?? true,
        iqamahCountdownAktif: j['iqamahCountdownAktif'] as bool? ?? true,
        iqamahCountdownMenit:
            (j['iqamahCountdownMenit'] as Map<String, dynamic>?)?.map(
                  (k, v) => MapEntry(k, v as int),
                ) ??
                defaultIqamahMenit,
        jumatCountdownAktif: j['jumatCountdownAktif'] as bool? ?? true,
        jumatCountdownMenit: j['jumatCountdownMenit'] as int? ?? 30,
        azanDelayMenit: j['azanDelayMenit'] as int? ?? 5,
        azanSuaraAktif: j['azanSuaraAktif'] as bool? ?? true,
        azanVolume: ((j['azanVolume'] as num?)?.round() ?? 100).clamp(0, 100),
        azanSuaraWaktu: {
          ...defaultAzanSuaraWaktu,
          ...?(j['azanSuaraWaktu'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, v == true)),
        },
        iqamahBeepAktif: j['iqamahBeepAktif'] as bool? ?? true,
        azanAudioPath: j['azanAudioPath'] as String?,
        azanSubuhAudioPath: j['azanSubuhAudioPath'] as String?,
      );

  String toJsonString() => jsonEncode(toJson());

  factory DisplayConfig.fromJsonString(String s) =>
      DisplayConfig.fromJson(jsonDecode(s) as Map<String, dynamic>);
}

// ─── Iqamah Countdown State (shared helper) ───────────────────────
//
// Dipakai oleh DisplayPage untuk menentukan apakah layar harus masuk
// mode fullscreen countdown (hanya countdown yang tampil, semua zona
// lain disembunyikan total dari widget tree).

class IqamahCountdownState {
  final String label;
  final Duration sisa;
  final bool isJumat;

  /// Nama waktu salat (Subuh, Zuhur, ...) — untuk menampilkan imamnya.
  final String namaSalat;

  const IqamahCountdownState({
    required this.label,
    required this.sisa,
    required this.isJumat,
    this.namaSalat = '',
  });
}

/// Cek apakah sekarang berada dalam window countdown iqamah (setelah
/// azan, sebelum target iqamah) atau countdown khutbah Jumat (khusus
/// Zuhur di hari Jumat, menggantikan countdown iqamah biasa).
/// Return null jika tidak sedang dalam window countdown manapun.
IqamahCountdownState? computeIqamahState({
  required List<Map<String, dynamic>> waktuSalat,
  required DateTime now,
  required DisplayConfig config,
}) {
  if (waktuSalat.isEmpty) return null;
  const waktuWajib = ['Subuh', 'Zuhur', 'Asar', 'Magrib', 'Isya'];
  final isJumatHariIni = now.weekday == DateTime.friday;

  DateTime? parseJam(String jam) {
    try {
      final p = jam.split(':');
      if (p.length != 2) return null;
      return DateTime(
          now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
    } catch (_) {
      return null;
    }
  }

  for (final w in waktuSalat) {
    final nama = w['nama'] as String;
    if (!waktuWajib.contains(nama)) continue;

    final adzan = parseJam(w['jam'] as String);
    if (adzan == null || now.isBefore(adzan)) continue;

    final pakaiJumat =
        isJumatHariIni && nama == 'Zuhur' && config.jumatCountdownAktif;
    final pakaiIqamah = !pakaiJumat && config.iqamahCountdownAktif;
    if (!pakaiJumat && !pakaiIqamah) continue;

    // ── Jendela waktu azan ────────────────────────────────────────
    // Selama azanDelayMenit pertama setelah azan, layar TIDAK pindah
    // ke fullscreen countdown — tetap tampilan normal, supaya ada
    // waktu untuk azan berkumandang dulu.
    final delayEnd = adzan.add(Duration(minutes: config.azanDelayMenit));
    if (now.isBefore(delayEnd)) continue;

    final menit = pakaiJumat
        ? config.jumatCountdownMenit
        : (config.iqamahCountdownMenit[nama] ?? 10);
    // ── Target iqamah dihitung dari AKHIR jendela azan, bukan dari
    // waktu azan itu sendiri. Jadi kalau delay azan 5 menit dan
    // iqamah 5 menit, total dari azan → iqamah = 10 menit, bukan 5.
    final target = delayEnd.add(Duration(minutes: menit));

    if (now.isBefore(target)) {
      return IqamahCountdownState(
        label: pakaiJumat ? 'Menjelang Salat Jumat' : 'Iqamah $nama',
        sisa: target.difference(now),
        isJumat: pakaiJumat,
        namaSalat: nama,
      );
    }
  }
  return null;
}

// ─── Azan Window State (shared helper) ────────────────────────────
//
// Dipakai oleh DisplayPage untuk menampilkan teks fullscreen "Telah
// masuk waktu Salat [Nama]" selama jendela azanDelayMenit, SEBELUM
// pindah ke fullscreen Countdown Iqamah/Khutbah Jumat.

class AzanWindowState {
  final String label;
  final bool isJumat;

  const AzanWindowState({required this.label, required this.isJumat});
}

/// Cek apakah sekarang berada dalam jendela waktu azan (dari saat azan
/// berkumandang, selama azanDelayMenit ke depan). Return null jika
/// tidak sedang dalam jendela azan manapun.
AzanWindowState? computeAzanState({
  required List<Map<String, dynamic>> waktuSalat,
  required DateTime now,
  required DisplayConfig config,
}) {
  if (waktuSalat.isEmpty) return null;
  if (config.azanDelayMenit <= 0) return null;
  const waktuWajib = ['Subuh', 'Zuhur', 'Asar', 'Magrib', 'Isya'];
  final isJumatHariIni = now.weekday == DateTime.friday;

  DateTime? parseJam(String jam) {
    try {
      final p = jam.split(':');
      if (p.length != 2) return null;
      return DateTime(
          now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
    } catch (_) {
      return null;
    }
  }

  for (final w in waktuSalat) {
    final nama = w['nama'] as String;
    if (!waktuWajib.contains(nama)) continue;

    final adzan = parseJam(w['jam'] as String);
    if (adzan == null || now.isBefore(adzan)) continue;

    final pakaiJumat =
        isJumatHariIni && nama == 'Zuhur' && config.jumatCountdownAktif;
    final pakaiIqamah = !pakaiJumat && config.iqamahCountdownAktif;
    if (!pakaiJumat && !pakaiIqamah) continue;

    final delayEnd = adzan.add(Duration(minutes: config.azanDelayMenit));
    if (now.isBefore(delayEnd)) {
      return AzanWindowState(
        label: pakaiJumat
            ? 'Telah Masuk Waktu Salat Jumat'
            : 'Telah Masuk Waktu Salat $nama',
        isJumat: pakaiJumat,
      );
    }
  }
  return null;
}
