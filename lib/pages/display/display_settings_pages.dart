// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/display_settings_pages.dart
// 5 halaman kategori pengaturan display, dipanggil dari grid menu
// (display_settings_grid.dart). Tidak ada tombol SIMPAN di sini —
// setiap halaman cukup mengembalikan DisplayConfig terbaru lewat
// tombol back / gesture back ke halaman grid.
//
// ── CATATAN REORGANISASI ─────────────────────────────────────────
// File ini dirapikan supaya tiap halaman terbagi ke dalam GROUP
// (dipisahkan dengan _groupHeader + _groupDivider) yang mengumpulkan
// pengaturan yang berhubungan, alih-alih daftar section yang panjang
// dan tercampur. Urutan tiap group juga disusun mengikuti alur
// berpikir user: dari yang paling umum/identitas → detail teknis.
// ═══════════════════════════════════════════════════════════════════

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:persis_times/persis_times.dart';

import '../../providers/location_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/kota_list.dart';
import '../home_page/widgets/location_search_box.dart';
import '../home_page/tabs/edit_field_page.dart';
import '../home_page/tabs/dms_picker_page.dart';
import 'models/display_config.dart';
import 'display_settings_shared.dart';
import 'services/azan_audio_service.dart';
import 'widgets/ornaments.dart';
import '../../utils/device_profile.dart';

// ══════════════════════════════════════════════════════════════════
// HELPER GROUPING — dipakai di semua halaman di bawah supaya tiap
// halaman punya struktur visual yang konsisten:
//   _groupHeader()  → judul besar untuk 1 kelompok pengaturan
//   _groupDivider() → jarak + garis pemisah antar kelompok
// Section di dalam satu group tetap memakai sectionTitle() /
// switchTile() dari display_settings_shared.dart seperti biasa.
// ══════════════════════════════════════════════════════════════════

Widget _groupHeader(String title,
    {String? subtitle, required Color accentColor}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const KhatamStar(size: 12, color: kDisplaySettingsGold),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 23,
                fontWeight: FontWeight.bold,
                height: 1.2,
                color: accentColor,
              ),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: Text(
              subtitle,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Colors.grey.shade500,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

Widget _groupDivider() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: GoldRule(
        starSize: 8,
        color: kDisplaySettingsGold.withValues(alpha: 0.55),
      ),
    );

// ══════════════════════════════════════════════════════════════════
// 1. TAMPILAN
//    Group 1: Identitas Masjid
//    Group 2: Layout & Orientasi
//    Group 3: Tampilan Visual (background & tema warna)
// ══════════════════════════════════════════════════════════════════

class DisplayTampilanPage extends StatefulWidget {
  final DisplayConfig config;
  const DisplayTampilanPage({super.key, required this.config});

  @override
  State<DisplayTampilanPage> createState() => _DisplayTampilanPageState();
}

class _DisplayTampilanPageState extends State<DisplayTampilanPage>
    with SettingsHelpersMixin {
  late DisplayConfig _cfg;
  final _namaMasjidCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cfg = widget.config;
    _namaMasjidCtrl.text = _cfg.namaMasjid;
  }

  @override
  void dispose() {
    _namaMasjidCtrl.dispose();
    super.dispose();
  }

  DisplayConfig _currentConfig() => _cfg.copyWith(
        namaMasjid: _namaMasjidCtrl.text.trim().isEmpty
            ? 'Masjid'
            : _namaMasjidCtrl.text.trim(),
      );

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      setState(() {
        _cfg = _cfg.copyWith(
          background: DisplayBackground.photoMasjid,
          backgroundImagePath: picked.path,
        );
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal memilih gambar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CategoryScaffold(
      title: 'Tampilan',
      icon: Icons.palette_outlined,
      getConfig: _currentConfig,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── GROUP 1: IDENTITAS MASJID ─────────────────────────
          _groupHeader('Identitas Masjid', accentColor: green),
          TextField(
            controller: _namaMasjidCtrl,
            decoration: inputDecor('Nama masjid...'),
            style:
                const TextStyle(fontFamily: 'Poppins', color: Colors.black87),
          ),

          _groupDivider(),

          // ── GROUP 2: LAYOUT & ORIENTASI ───────────────────────
          _groupHeader('Layout & Orientasi', accentColor: green),
          // Layar TV selalu landscape: pilihan orientasi disembunyikan.
          if (!DeviceProfile.isTv) ...[
            sectionTitle('Orientasi Layar', Icons.screen_rotation_outlined),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: optCard(
                'Landscape',
                Icons.stay_current_landscape,
                _cfg.orientation == DisplayOrientation.landscape,
                () => setState(() => _cfg =
                    _cfg.copyWith(orientation: DisplayOrientation.landscape)),
              )),
              const SizedBox(width: 12),
              Expanded(
                  child: optCard(
                'Portrait',
                Icons.stay_current_portrait,
                _cfg.orientation == DisplayOrientation.portrait,
                () => setState(() => _cfg =
                    _cfg.copyWith(orientation: DisplayOrientation.portrait)),
              )),
            ]),
            const SizedBox(height: 20),
          ],
          // Android TV: margin aman supaya tepi jadwal tidak terpotong di
          // TV lama (overscan). Pilih "Tanpa" bila seluruh tepi terlihat.
          if (DeviceProfile.isTv) ...[
            sectionTitle('Margin Layar TV', Icons.fit_screen_outlined),
            const SizedBox(height: 4),
            infoBox(
              'Bila tepi jadwal atau jam terpotong di layar TV, pilih margin '
              'yang lebih besar.',
              Colors.blue,
            ),
            const SizedBox(height: 8),
            Row(children: [
              for (final (i, o) in TvOverscan.values.indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: optCard(
                    o.label,
                    switch (o) {
                      TvOverscan.tanpa => Icons.crop_free,
                      TvOverscan.kecil => Icons.fit_screen_outlined,
                      TvOverscan.standar => Icons.crop_7_5,
                    },
                    _cfg.tvOverscan == o,
                    () => setState(() => _cfg = _cfg.copyWith(tvOverscan: o)),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 20),
          ],
          sectionTitle('Template Layout', Icons.dashboard_customize_outlined),
          const SizedBox(height: 4),
          if (!DeviceProfile.isTv)
            infoBox(
              'Template Sidebar & Jam Analog hanya berlaku untuk orientasi '
              'Landscape. Di Portrait, tampilan akan tetap memakai Minimalis.',
              Colors.blue,
            ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: optCard(
              'Minimalis',
              Icons.view_agenda_outlined,
              _cfg.layoutTemplate == DisplayLayoutTemplate.klasik,
              () => setState(() => _cfg =
                  _cfg.copyWith(layoutTemplate: DisplayLayoutTemplate.klasik)),
            )),
            const SizedBox(width: 12),
            Expanded(
                child: optCard(
              'Sidebar & Jam',
              Icons.watch_later_outlined,
              _cfg.layoutTemplate == DisplayLayoutTemplate.sidebarJam,
              () => setState(() => _cfg = _cfg.copyWith(
                  layoutTemplate: DisplayLayoutTemplate.sidebarJam)),
            )),
          ]),

          _groupDivider(),

          // ── GROUP 3: TAMPILAN VISUAL ───────────────────────────
          _groupHeader('Tampilan Visual', accentColor: green),
          sectionTitle('Background', Icons.image_outlined),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: optCard(
              'Warna Tema',
              Icons.color_lens_outlined,
              _cfg.background == DisplayBackground.solidTheme,
              () => setState(() => _cfg =
                  _cfg.copyWith(background: DisplayBackground.solidTheme)),
            )),
            const SizedBox(width: 8),
            Expanded(
                child: optCard(
              'Foto Bawaan',
              Icons.mosque_outlined,
              _cfg.background == DisplayBackground.fotoBawaan,
              () => setState(() => _cfg =
                  _cfg.copyWith(background: DisplayBackground.fotoBawaan)),
            )),
            const SizedBox(width: 8),
            Expanded(
                child: optCard(
              'Foto Sendiri',
              Icons.image_outlined,
              _cfg.background == DisplayBackground.photoMasjid,
              () => _pickImage(),
            )),
          ]),
          if (_cfg.background == DisplayBackground.fotoBawaan) ...[
            const SizedBox(height: 12),
            Row(children: [
              for (final (i, l) in LatarBawaan.values.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _latarBawaanCard(l)),
              ],
            ]),
          ],
          if (_cfg.backgroundImagePath != null &&
              _cfg.background == DisplayBackground.photoMasjid) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(_cfg.backgroundImagePath!),
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Text('Gagal memuat gambar'),
              ),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.refresh),
              label: const Text('Ganti Foto'),
              style: TextButton.styleFrom(foregroundColor: green),
            ),
          ],
          const SizedBox(height: 20),
          sectionTitle('Tema Warna', Icons.palette_outlined),
          const SizedBox(height: 8),
          if (_cfg.layoutTemplate == DisplayLayoutTemplate.klasik)
            infoBox(
              'Layar Minimalis selalu memakai kartu putih agar bersih dan '
              'terbaca dari jauh. Tema warna berlaku untuk template '
              'Sidebar & Jam Analog.',
              Colors.blue,
            )
          else
            ...DisplayThemeMode.values.map((t) => _themeCard(t)),
        ],
      ),
    );
  }

  Widget _latarBawaanCard(LatarBawaan l) {
    final selected = _cfg.latarBawaan == l;
    return TvTappable(
      onTap: () => setState(() => _cfg = _cfg.copyWith(latarBawaan: l)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? gold : Colors.grey.shade300,
            width: selected ? 3 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Image.asset(l.asset, fit: BoxFit.cover, cacheWidth: 400),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              color: Colors.black.withValues(alpha: 0.55),
              child: Text(
                l.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontFamily: 'Poppins', fontSize: 10.5, color: Colors.white),
              ),
            ),
          ),
          if (selected)
            Positioned(
              top: 4,
              right: 4,
              child: Icon(Icons.check_circle, color: gold, size: 20),
            ),
        ]),
      ),
    );
  }

  Widget _themeCard(DisplayThemeMode t) {
    final selected = _cfg.theme == t;
    return TvTappable(
      onTap: () => setState(() => _cfg = _cfg.copyWith(theme: t)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: t.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? gold
                : (t.isLight
                    ? Colors.grey.shade300
                    : Colors.white.withValues(alpha: 0.1)),
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [BoxShadow(color: gold.withValues(alpha: 0.3), blurRadius: 6)]
              : [],
        ),
        child: Row(children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: gold,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white30),
            ),
          ),
          const SizedBox(width: 10),
          Text(t.label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: t.isLight ? const Color(0xFF1B2A21) : Colors.white,
              )),
          const Spacer(),
          if (selected) Icon(Icons.check_circle, color: gold, size: 18),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// 2. KONTEN
//    Group 1: Panel Info Astronomi (bayangan kiblat, rashdul qiblat,
//             posisi matahari/bulan, gerhana) + durasi rotasinya
//    Group 2: Waktu Salat & Azan (waktu tambahan, jendela azan,
//             countdown iqamah, countdown khutbah Jumat)
//    Group 3: Panel Konten Media (berita, kata mutiara, video, gambar)
//
//    Sebelumnya "Durasi Tiap Slide" berada di antara Panel Info dan
//    Waktu Salat sehingga tidak jelas milik bagian mana. Sekarang
//    dipindah jadi satu kesatuan dengan Panel Info (karena itu yang
//    paling sering dipakai bersamaan), dengan catatan bahwa nilainya
//    juga dipakai untuk slide teks di Panel Konten.
// ══════════════════════════════════════════════════════════════════

class DisplayKontenPage extends StatefulWidget {
  final DisplayConfig config;
  const DisplayKontenPage({super.key, required this.config});

  @override
  State<DisplayKontenPage> createState() => _DisplayKontenPageState();
}

class _DisplayKontenPageState extends State<DisplayKontenPage>
    with SettingsHelpersMixin {
  late DisplayConfig _cfg;

  @override
  void initState() {
    super.initState();
    _cfg = widget.config;
  }

  @override
  Widget build(BuildContext context) {
    final items = _cfg.contentSlideItems;

    return CategoryScaffold(
      title: 'Konten',
      icon: Icons.widgets_outlined,
      getConfig: () => _cfg,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── GROUP 1: PANEL INFO ASTRONOMI ─────────────────────
          _groupHeader(
            'Panel Info Astronomi',
            subtitle: 'Info tambahan yang tampil bergantian di layar utama.',
            accentColor: green,
          ),
          switchTile(
              'Bayangan Kiblat',
              'Tampilkan waktu bayangan kiblat harian',
              Icons.wb_sunny_outlined,
              _cfg.showBayanganKiblat,
              (v) =>
                  setState(() => _cfg = _cfg.copyWith(showBayanganKiblat: v))),
          switchTile(
              "Rashdul Qiblat",
              "Countdown matahari di atas Ka'bah",
              Icons.explore,
              _cfg.showRashdulQiblat,
              (v) =>
                  setState(() => _cfg = _cfg.copyWith(showRashdulQiblat: v))),
          switchTile(
              'Posisi Matahari & Bulan',
              'Data realtime azimut, altitude, elongasi',
              Icons.sensors,
              _cfg.showRealtimeSunMoon,
              (v) =>
                  setState(() => _cfg = _cfg.copyWith(showRealtimeSunMoon: v))),
          switchTile(
              'Info Gerhana',
              'Countdown gerhana bulan & matahari lokal',
              Icons.brightness_3,
              _cfg.showGerhana,
              (v) => setState(() => _cfg = _cfg.copyWith(showGerhana: v))),
          const SizedBox(height: 16),
          sectionTitle('Durasi Tiap Slide', Icons.timer_outlined),
          const SizedBox(height: 4),
          infoBox(
            'Durasi ini berlaku untuk rotasi Panel Info di atas, dan juga '
            'untuk slide Kata Mutiara & Berita di Panel Konten Media. '
            'Video dan gambar punya durasi tampil sendiri-sendiri.',
            Colors.blue,
          ),
          const SizedBox(height: 8),
          Row(
            children: [5, 8, 10, 15].map((sec) {
              final active = _cfg.slideDurationSeconds == sec;
              return Expanded(
                child: TvTappable(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(
                      () => _cfg = _cfg.copyWith(slideDurationSeconds: sec)),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: active ? green : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: active ? green : Colors.grey.shade300),
                    ),
                    child: Column(children: [
                      Text('$sec',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: active ? Colors.white : Colors.black87,
                          )),
                      Text('detik',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            color: active ? Colors.white70 : Colors.grey,
                          )),
                    ]),
                  ),
                ),
              );
            }).toList(),
          ),

          _groupDivider(),

          // ── GROUP 2: WAKTU SALAT & AZAN ────────────────────────
          _groupHeader('Waktu Salat & Azan', accentColor: green),
          sectionTitle('Tampilkan Waktu Salat', Icons.schedule_outlined),
          const SizedBox(height: 4),
          switchTile(
              'Syuruk',
              'Tampilkan waktu syuruk/terbit matahari',
              Icons.wb_twilight,
              _cfg.showSyuruk,
              (v) => setState(() => _cfg = _cfg.copyWith(showSyuruk: v))),
          switchTile(
              'Duha',
              'Tampilkan waktu shalat Dhuha',
              Icons.wb_sunny,
              _cfg.showDuha,
              (v) => setState(() => _cfg = _cfg.copyWith(showDuha: v))),
          switchTile(
              'Akhir Isya',
              'Tampilkan waktu akhir Isya (Nisfu Lail)',
              Icons.bedtime_outlined,
              _cfg.showAkhirIsya,
              (v) => setState(() => _cfg = _cfg.copyWith(showAkhirIsya: v))),
          const SizedBox(height: 12),
          infoBox(
            'Waktu Subuh, Zuhur, Asar, Magrib, dan Isya selalu '
            'ditampilkan dan tidak bisa disembunyikan.',
            Colors.blue,
          ),

          const SizedBox(height: 20),
          sectionTitle('Suara Azan', Icons.campaign_outlined),
          const SizedBox(height: 4),
          switchTile(
              'Putar Suara Azan',
              'Azan berkumandang dari speaker TV/perangkat ini saat masuk '
                  'waktu salat (aplikasi harus sedang terbuka)',
              Icons.campaign_outlined,
              _cfg.azanSuaraAktif,
              (v) => setState(() => _cfg = _cfg.copyWith(azanSuaraAktif: v))),
          if (_cfg.azanSuaraAktif) ...[
            const SizedBox(height: 8),
            _buildSuaraAzan(),
          ],
          switchTile(
              'Bunyi Tanda Iqamah',
              'Bunyi singkat saat hitung mundur iqamah / salat Jumat selesai',
              Icons.notifications_active_outlined,
              _cfg.iqamahBeepAktif,
              (v) => setState(() => _cfg = _cfg.copyWith(iqamahBeepAktif: v))),

          const SizedBox(height: 20),
          sectionTitle('Jendela Waktu Azan', Icons.volume_up_outlined),
          const SizedBox(height: 4),
          infoBox(
              'Lama waktu setelah azan sebelum layar berpindah ke '
              'tampilan Countdown Iqamah / Khutbah Jumat. Beri waktu '
              'cukup untuk azan berkumandang dulu.',
              Colors.blue),
          const SizedBox(height: 8),
          _buildAzanDelayPicker(),

          const SizedBox(height: 20),
          sectionTitle('Countdown Iqamah', Icons.hourglass_bottom_outlined),
          const SizedBox(height: 4),
          switchTile(
              'Aktifkan Countdown Iqamah',
              'Tampilkan hitung mundur menuju iqamah, dihitung setelah jendela azan selesai',
              Icons.hourglass_bottom_outlined,
              _cfg.iqamahCountdownAktif,
              (v) => setState(
                  () => _cfg = _cfg.copyWith(iqamahCountdownAktif: v))),
          if (_cfg.iqamahCountdownAktif) ...[
            const SizedBox(height: 8),
            _buildIqamahMenitPicker(),
          ],

          const SizedBox(height: 20),
          sectionTitle('Countdown Khutbah Jumat', Icons.event_outlined),
          const SizedBox(height: 4),
          switchTile(
              'Aktifkan Countdown Khutbah Jumat',
              'Hitung mundur dari azan Jumat menjelang salat Jumat '
                  '(menggantikan countdown iqamah Zuhur khusus hari Jumat)',
              Icons.event_outlined,
              _cfg.jumatCountdownAktif,
              (v) =>
                  setState(() => _cfg = _cfg.copyWith(jumatCountdownAktif: v))),
          if (_cfg.jumatCountdownAktif) ...[
            const SizedBox(height: 8),
            _buildJumatMenitPicker(),
          ],

          _groupDivider(),

          // ── GROUP 3: PANEL KONTEN MEDIA ────────────────────────
          _groupHeader(
            'Panel Konten Media',
            subtitle: "Kata mutiara, hadits/Qur'an, video, gambar, dan berita "
                'PERSIS yang tampil bergantian di panel konten display.',
            accentColor: green,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Aktifkan Panel Konten',
                        style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: green.withValues(alpha: 0.7))),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                value: _cfg.contentSlideAktif,
                onChanged: (v) =>
                    setState(() => _cfg = _cfg.copyWith(contentSlideAktif: v)),
                activeThumbColor: green,
              ),
            ],
          ),
          const SizedBox(height: 20),
          sectionTitle('Berita PERSIS Otomatis', Icons.newspaper_outlined),
          const SizedBox(height: 8),
          switchTile(
            'Tampilkan Berita Harian',
            'Screenshot judul berita teratas dari persis.or.id, diperbarui tiap hari',
            Icons.newspaper_outlined,
            _cfg.contentSlideBeritaAktif,
            (v) => setState(
                () => _cfg = _cfg.copyWith(contentSlideBeritaAktif: v)),
          ),
          const SizedBox(height: 20),
          sectionTitle(
              'Kata Mutiara, Video & Gambar', Icons.format_quote_outlined),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Icon(Icons.format_quote_outlined,
                      size: 40, color: Colors.grey.shade300),
                  const SizedBox(height: 10),
                  Text('Belum ada kata mutiara, video, atau gambar',
                      style: TextStyle(
                          fontFamily: 'Poppins', color: Colors.grey.shade400)),
                ],
              ),
            )
          else
            ...List.generate(items.length, (i) {
              final item = items[i];
              return ContentSlideTile(
                key: ValueKey(item.id),
                item: item,
                onToggle: (v) {
                  final list = [...items];
                  list[i] = item.copyWith(aktif: v);
                  setState(() => _cfg = _cfg.copyWith(contentSlideItems: list));
                },
                onEdit: () => _editContentSlide(i),
                onDelete: () {
                  final list = [...items]..removeAt(i);
                  setState(() => _cfg = _cfg.copyWith(contentSlideItems: list));
                },
              );
            }),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _addContentSlide(ContentSlideType.teks),
                icon: const Icon(Icons.format_quote_outlined, size: 16),
                label: const Text('Kata Mutiara',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 11)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: green,
                  side: BorderSide(color: green),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _addContentSlide(ContentSlideType.video),
                icon: const Icon(Icons.smart_display_outlined, size: 16),
                label: const Text('Video (URL)',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 11)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: green,
                  side: BorderSide(color: green),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _addGambarSlide,
                icon: const Icon(Icons.image_outlined, size: 16),
                label: const Text('Gambar',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 11)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: green,
                  side: BorderSide(color: green),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSuaraAzan() {
    const waktuList = ['Subuh', 'Zuhur', 'Asar', 'Magrib', 'Isya'];
    final audio = AzanAudioService.instance;
    final vol = _cfg.azanVolume;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Waktu yang diazankan',
              style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: waktuList.map((w) {
              final on = _cfg.azanSuaraWaktu[w] ?? true;
              return TvTappable(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => _cfg = _cfg.copyWith(
                    azanSuaraWaktu: {..._cfg.azanSuaraWaktu, w: !on})),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: on ? green : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: on ? green : Colors.grey.shade300),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(on ? Icons.check : Icons.volume_off_outlined,
                        size: 14,
                        color: on ? Colors.white : Colors.grey.shade500),
                    const SizedBox(width: 6),
                    Text(w,
                        style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: on ? Colors.white : Colors.black54)),
                  ]),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(children: [
            const Expanded(
              child: Text('Volume',
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87)),
            ),
            StepperBtn(
              icon: Icons.remove,
              onTap: () {
                if (vol <= 10) return;
                setState(() => _cfg = _cfg.copyWith(azanVolume: vol - 10));
              },
            ),
            Container(
              width: 56,
              alignment: Alignment.center,
              child: Text('$vol%',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: green,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  )),
            ),
            StepperBtn(
              icon: Icons.add,
              onTap: () {
                if (vol >= 100) return;
                setState(() => _cfg = _cfg.copyWith(azanVolume: vol + 10));
              },
            ),
          ]),
          const SizedBox(height: 12),
          ValueListenableBuilder<String?>(
            valueListenable: audio.sedangDiputar,
            builder: (context, label, _) {
              final diputar = label != null;
              return SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => diputar
                      ? audio.stop()
                      : audio.playAzan(label: 'Tes azan', volume: vol),
                  icon: Icon(diputar
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline),
                  label: Text(diputar ? 'Hentikan suara' : 'Tes suara azan',
                      style: const TextStyle(fontFamily: 'Poppins')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: green,
                    side: BorderSide(color: green.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          infoBox(
            'Pastikan volume TV tidak dibisukan. Tekan OK pada remote '
            '(atau ketuk penanda di layar) untuk menghentikan azan.',
            Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildAzanDelayPicker() {
    final nilai = _cfg.azanDelayMenit;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(children: [
        const Expanded(
          child: Text('Delay Setelah Azan',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              )),
        ),
        StepperBtn(
          icon: Icons.remove,
          onTap: () {
            if (nilai <= 0) return;
            setState(() => _cfg = _cfg.copyWith(azanDelayMenit: nilai - 1));
          },
        ),
        Container(
          width: 56,
          alignment: Alignment.center,
          child: Text(
            '$nilai mnt',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: green,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        StepperBtn(
          icon: Icons.add,
          onTap: () =>
              setState(() => _cfg = _cfg.copyWith(azanDelayMenit: nilai + 1)),
        ),
      ]),
    );
  }

  Widget _buildIqamahMenitPicker() {
    const waktuList = ['Subuh', 'Zuhur', 'Asar', 'Magrib', 'Isya'];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: waktuList.asMap().entries.map((entry) {
          final i = entry.key;
          final waktu = entry.value;
          final nilai = _cfg.iqamahCountdownMenit[waktu] ?? 10;
          final isLast = i == waktuList.length - 1;

          return Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(children: [
                Expanded(
                  child: Text(waktu,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      )),
                ),
                StepperBtn(
                  icon: Icons.remove,
                  onTap: () {
                    if (nilai <= 1) return;
                    final map = {..._cfg.iqamahCountdownMenit};
                    map[waktu] = nilai - 1;
                    setState(
                        () => _cfg = _cfg.copyWith(iqamahCountdownMenit: map));
                  },
                ),
                Container(
                  width: 56,
                  alignment: Alignment.center,
                  child: Text(
                    '$nilai mnt',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: green,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                StepperBtn(
                  icon: Icons.add,
                  onTap: () {
                    final map = {..._cfg.iqamahCountdownMenit};
                    map[waktu] = nilai + 1;
                    setState(
                        () => _cfg = _cfg.copyWith(iqamahCountdownMenit: map));
                  },
                ),
              ]),
            ),
            if (!isLast)
              Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Colors.grey.shade100),
          ]);
        }).toList(),
      ),
    );
  }

  Widget _buildJumatMenitPicker() {
    final nilai = _cfg.jumatCountdownMenit;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(children: [
        const Expanded(
          child: Text('Durasi Khutbah Jumat',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              )),
        ),
        StepperBtn(
          icon: Icons.remove,
          onTap: () {
            if (nilai <= 1) return;
            setState(
                () => _cfg = _cfg.copyWith(jumatCountdownMenit: nilai - 1));
          },
        ),
        Container(
          width: 56,
          alignment: Alignment.center,
          child: Text(
            '$nilai mnt',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: green,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        StepperBtn(
          icon: Icons.add,
          onTap: () => setState(
              () => _cfg = _cfg.copyWith(jumatCountdownMenit: nilai + 1)),
        ),
      ]),
    );
  }

  Future<void> _addContentSlide(ContentSlideType type) async {
    final result = await _showContentSlideDialog(type: type);
    if (result == null) return;
    setState(() => _cfg =
        _cfg.copyWith(contentSlideItems: [..._cfg.contentSlideItems, result]));
  }

  Future<void> _editContentSlide(int i) async {
    final current = _cfg.contentSlideItems[i];
    if (current.type == ContentSlideType.gambar) {
      final result = await _showGambarDialog(existing: current);
      if (result == null) return;
      final list = [..._cfg.contentSlideItems];
      list[i] = result;
      setState(() => _cfg = _cfg.copyWith(contentSlideItems: list));
      return;
    }
    final result =
        await _showContentSlideDialog(type: current.type, existing: current);
    if (result == null) return;
    final list = [..._cfg.contentSlideItems];
    list[i] = result;
    setState(() => _cfg = _cfg.copyWith(contentSlideItems: list));
  }

  // ── Tambah slide baru bertipe Gambar (langsung buka dialog pilih ──
  // gambar + durasi, konsisten dengan alur _pickImage di Tampilan).
  Future<void> _addGambarSlide() async {
    final result = await _showGambarDialog();
    if (result == null) return;
    setState(() => _cfg =
        _cfg.copyWith(contentSlideItems: [..._cfg.contentSlideItems, result]));
  }

  // ── Dialog Tambah/Edit slide bertipe Gambar ───────────────────────
  // Beda dari _showContentSlideDialog karena butuh ImagePicker +
  // preview thumbnail, bukan sekadar TextField URL.
  Future<ContentSlideItem?> _showGambarDialog({ContentSlideItem? existing}) {
    String? imagePath = existing?.imagePath;
    final durasiMenitCtrl = TextEditingController(
        text: (((existing?.imageDurationSeconds ?? 600) / 60).round())
            .toString());

    Future<void> pickImage(
        void Function(void Function()) setStateDialog) async {
      try {
        final picker = ImagePicker();
        final picked = await picker.pickImage(source: ImageSource.gallery);
        if (picked == null) return;
        setStateDialog(() => imagePath = picked.path);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Gagal memilih gambar: $e')));
        }
      }
    }

    return showDialog<ContentSlideItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            existing == null ? 'Tambah Gambar' : 'Edit Gambar',
            style: const TextStyle(
                fontFamily: 'Poppins', fontWeight: FontWeight.w600),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (imagePath != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(imagePath!),
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Text('Gagal memuat gambar'),
                    ),
                  )
                else
                  Container(
                    height: 140,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Icon(Icons.image_outlined,
                        size: 40, color: Colors.grey.shade400),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => pickImage(setStateDialog),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text(
                    imagePath == null ? 'Pilih Gambar' : 'Ganti Gambar',
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: green,
                    side: BorderSide(color: green),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: durasiMenitCtrl,
                  keyboardType: TextInputType.number,
                  decoration: inputDecor('Durasi tampil (menit)'),
                  style: const TextStyle(
                      fontFamily: 'Poppins', color: Colors.black87),
                ),
                const SizedBox(height: 4),
                Text(
                  'Lama gambar ini ditampilkan sebelum berganti ke slide '
                  'berikutnya (terpisah dari durasi kata mutiara/berita).',
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (imagePath == null) return;
                final menit = int.tryParse(durasiMenitCtrl.text.trim());
                final detik = ((menit == null || menit <= 0) ? 10 : menit) * 60;
                Navigator.pop(
                  ctx,
                  (existing ??
                          ContentSlideItem(
                              id: const Uuid().v4(),
                              type: ContentSlideType.gambar))
                      .copyWith(
                    imagePath: imagePath,
                    imageDurationSeconds: detik,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<ContentSlideItem?> _showContentSlideDialog({
    required ContentSlideType type,
    ContentSlideItem? existing,
  }) {
    final isTeks = type == ContentSlideType.teks;
    final teksCtrl = TextEditingController(text: existing?.teks ?? '');
    final sumberCtrl = TextEditingController(text: existing?.sumber ?? '');
    final urlCtrl = TextEditingController(text: existing?.videoUrl ?? '');
    final judulVideoCtrl =
        TextEditingController(text: existing?.judulVideo ?? '');
    final durasiMenitCtrl = TextEditingController(
        text: (((existing?.videoDurationSeconds ?? 600) / 60).round())
            .toString());

    return showDialog<ContentSlideItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          existing == null
              ? (isTeks ? 'Tambah Kata Mutiara' : 'Tambah Video')
              : (isTeks ? 'Edit Kata Mutiara' : 'Edit Video'),
          style: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: isTeks
                ? [
                    TextField(
                      controller: teksCtrl,
                      maxLines: 4,
                      autofocus: true,
                      decoration: inputDecor(
                          'Isi kata mutiara, hadits, atau ayat Qur\'an...'),
                      style: const TextStyle(
                          fontFamily: 'Poppins', color: Colors.black87),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: sumberCtrl,
                      decoration: inputDecor(
                          'Sumber (contoh: HR. Bukhari, QS. Al-Baqarah: 2)'),
                      style: const TextStyle(
                          fontFamily: 'Poppins', color: Colors.black87),
                    ),
                  ]
                : [
                    TextField(
                      controller: urlCtrl,
                      autofocus: true,
                      keyboardType: TextInputType.url,
                      decoration:
                          inputDecor('URL video (YouTube atau link langsung)'),
                      style: const TextStyle(
                          fontFamily: 'Poppins', color: Colors.black87),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: judulVideoCtrl,
                      decoration: inputDecor('Judul video (opsional)'),
                      style: const TextStyle(
                          fontFamily: 'Poppins', color: Colors.black87),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: durasiMenitCtrl,
                      keyboardType: TextInputType.number,
                      decoration: inputDecor('Durasi tampil (menit)'),
                      style: const TextStyle(
                          fontFamily: 'Poppins', color: Colors.black87),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lama video ini ditampilkan sebelum berganti ke slide '
                      'berikutnya (terpisah dari durasi kata mutiara/berita).',
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          color: Colors.grey.shade500),
                    ),
                  ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (isTeks) {
                if (teksCtrl.text.trim().isEmpty) return;
                Navigator.pop(
                  ctx,
                  (existing ??
                          ContentSlideItem(
                              id: const Uuid().v4(),
                              type: ContentSlideType.teks))
                      .copyWith(
                    teks: teksCtrl.text.trim(),
                    sumber: sumberCtrl.text.trim(),
                  ),
                );
              } else {
                if (urlCtrl.text.trim().isEmpty) return;
                final menit = int.tryParse(durasiMenitCtrl.text.trim());
                final detik = ((menit == null || menit <= 0) ? 10 : menit) * 60;
                Navigator.pop(
                  ctx,
                  (existing ??
                          ContentSlideItem(
                              id: const Uuid().v4(),
                              type: ContentSlideType.video))
                      .copyWith(
                    videoUrl: urlCtrl.text.trim(),
                    judulVideo: judulVideoCtrl.text.trim(),
                    videoDurationSeconds: detik,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// 3. TEKS BERJALAN
//    Halaman ini sudah cukup fokus (1 fitur: running text), jadi
//    tetap dipertahankan strukturnya: pengaturan umum di atas,
//    daftar teks pengumuman di bawah.
// ══════════════════════════════════════════════════════════════════

class DisplayRunningTextPage extends StatefulWidget {
  final DisplayConfig config;
  const DisplayRunningTextPage({super.key, required this.config});

  @override
  State<DisplayRunningTextPage> createState() => _DisplayRunningTextPageState();
}

class _DisplayRunningTextPageState extends State<DisplayRunningTextPage>
    with SettingsHelpersMixin {
  late DisplayConfig _cfg;

  @override
  void initState() {
    super.initState();
    _cfg = widget.config;
  }

  @override
  Widget build(BuildContext context) {
    final items = _cfg.runningTextItems;

    return CategoryScaffold(
      title: 'Teks Berjalan',
      icon: Icons.text_fields,
      getConfig: () => _cfg,
      body: Column(children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(children: [
            Row(children: [
              Expanded(
                child: Text('Aktifkan Running Text',
                    style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: green.withValues(alpha: 0.7))),
              ),
              Switch(
                value: _cfg.runningTextAktif,
                onChanged: (v) =>
                    setState(() => _cfg = _cfg.copyWith(runningTextAktif: v)),
                activeThumbColor: green,
              ),
            ]),
            if (_cfg.runningTextAktif) ...[
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Kecepatan:',
                    style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: Colors.black54)),
              ),
              const SizedBox(height: 6),
              Row(
                children: RunningTextSpeed.values.map((s) {
                  final active = _cfg.runningTextSpeed == s;
                  final label = switch (s) {
                    RunningTextSpeed.lambat => 'Lambat',
                    RunningTextSpeed.normal => 'Normal',
                    RunningTextSpeed.cepat => 'Cepat',
                  };
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: TvTappable(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(
                            () => _cfg = _cfg.copyWith(runningTextSpeed: s)),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: active ? green : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active ? green : Colors.grey.shade300,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (active) ...[
                                const Icon(Icons.check,
                                    size: 13, color: Colors.white),
                                const SizedBox(width: 4),
                              ],
                              Text(label,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13,
                                    fontWeight: active
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color:
                                        active ? Colors.white : Colors.black87,
                                  )),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ]),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.text_fields,
                          size: 48, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text('Belum ada teks pengumuman',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              color: Colors.grey.shade400)),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _addRunningText,
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah Teks'),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: green,
                            foregroundColor: Colors.white),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final item = items[i];
                    return RunningTextTile(
                      key: ValueKey(item.id),
                      item: item,
                      index: i,
                      totalItems: items.length,
                      onToggle: (v) {
                        final list = [...items];
                        list[i] = item.copyWith(aktif: v);
                        setState(
                            () => _cfg = _cfg.copyWith(runningTextItems: list));
                      },
                      onEdit: () => _editRunningText(i),
                      onDelete: () {
                        final list = [...items]..removeAt(i);
                        setState(
                            () => _cfg = _cfg.copyWith(runningTextItems: list));
                      },
                      onMoveUp: i > 0
                          ? () {
                              final list = [...items];
                              final it = list.removeAt(i);
                              list.insert(i - 1, it);
                              setState(() =>
                                  _cfg = _cfg.copyWith(runningTextItems: list));
                            }
                          : null,
                      onMoveDown: i < items.length - 1
                          ? () {
                              final list = [...items];
                              final it = list.removeAt(i);
                              list.insert(i + 1, it);
                              setState(() =>
                                  _cfg = _cfg.copyWith(runningTextItems: list));
                            }
                          : null,
                    );
                  },
                ),
        ),
        if (items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _addRunningText,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Pengumuman',
                    style: TextStyle(fontFamily: 'Poppins')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Future<void> _addRunningText() async {
    final teks = await _showTextDialog(null);
    if (teks == null || teks.trim().isEmpty) return;
    final item = RunningTextItem(id: const Uuid().v4(), teks: teks.trim());
    setState(() => _cfg =
        _cfg.copyWith(runningTextItems: [..._cfg.runningTextItems, item]));
  }

  Future<void> _editRunningText(int i) async {
    final current = _cfg.runningTextItems[i];
    final teks = await _showTextDialog(current.teks);
    if (teks == null) return;
    final list = [..._cfg.runningTextItems];
    list[i] = current.copyWith(teks: teks.trim());
    setState(() => _cfg = _cfg.copyWith(runningTextItems: list));
  }

  Future<String?> _showTextDialog(String? initial) {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          initial == null ? 'Tambah Pengumuman' : 'Edit Pengumuman',
          style: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          autofocus: true,
          decoration: inputDecor('Isi teks pengumuman...'),
          style: const TextStyle(fontFamily: 'Poppins', color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// 4. LOKASI
//    Group 1: Sumber & Detail Lokasi (GPS/daftar kota + data teks)
//    Group 2: Peta Lokasi (peta interaktif + cara pakainya)
// ══════════════════════════════════════════════════════════════════

class DisplayLokasiPage extends StatefulWidget {
  final DisplayConfig config;
  const DisplayLokasiPage({super.key, required this.config});

  @override
  State<DisplayLokasiPage> createState() => _DisplayLokasiPageState();
}

class _DisplayLokasiPageState extends State<DisplayLokasiPage>
    with SettingsHelpersMixin {
  late DisplayConfig _cfg;
  final _mf = MathFunction();
  final _searchController = TextEditingController();
  GoogleMapController? _mapController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _cfg = widget.config;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  bool get _isManualMode => !context.read<LocationProvider>().useAutoLocation;

  @override
  Widget build(BuildContext context) {
    return CategoryScaffold(
      title: 'Lokasi',
      icon: Icons.location_on_outlined,
      getConfig: () => _cfg,
      body: Consumer2<LocationProvider, SettingsProvider>(
        builder: (context, loc, settings, _) {
          final longitudeStr =
              _mf.dddms2(loc.longitude, optResult: 'BBBT', sdp: 2);
          final latitudeStr =
              _mf.dddms2(loc.latitude, optResult: 'LULS', sdp: 2);
          final elevasiStr = '${loc.elevation.toStringAsFixed(0)} mdpl';
          final tz = loc.timezoneOffset;
          final timezoneStr =
              'UTC ${tz >= 0 ? "+" : ""}${tz % 1 == 0 ? tz.toStringAsFixed(0) : tz.toStringAsFixed(2)}';
          final namaLokasi = loc.locationName;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── GROUP 1: SUMBER & DETAIL LOKASI ───────────────
              _groupHeader('Sumber & Detail Lokasi', accentColor: green),
              sectionTitle('Sumber Lokasi', Icons.my_location_outlined),
              const SizedBox(height: 8),
              if (DeviceProfile.isTv)
                infoBox(
                  'TV tidak memiliki GPS. Pilih kota dari daftar, cari nama '
                  'lokasi, atau isi koordinat masjid secara manual.',
                  Colors.blue,
                )
              else
                switchTileSimple(
                  'Lokasi Otomatis (GPS)',
                  'Gunakan GPS perangkat',
                  Icons.gps_fixed,
                  loc.useAutoLocation,
                  (v) => context.read<LocationProvider>().setAutoLocation(v),
                ),
              switchTileSimple(
                'Pilih dari Daftar Kota',
                'Pilih kota dari daftar bawaan',
                Icons.list_alt_outlined,
                loc.useListLokasi,
                (v) => context.read<LocationProvider>().setUseListLokasi(v),
              ),
              if (loc.useAutoLocation && loc.isLoading)
                statusBanner(
                  color: const Color(0xFFEAF3EC),
                  child: Row(children: [
                    SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: green)),
                    const SizedBox(width: 8),
                    Text('Mendapatkan lokasi GPS...',
                        style: TextStyle(
                            fontFamily: 'Poppins', fontSize: 12, color: green)),
                  ]),
                ),
              if (loc.useAutoLocation && loc.errorMessage != null)
                statusBanner(
                  color: const Color(0xFFFFF3E0),
                  border: Border.all(color: Colors.orange.shade200),
                  child: Row(children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: Colors.orange, size: 14),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(loc.errorMessage!,
                            style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                color: Colors.orange))),
                  ]),
                ),
              if (loc.useListLokasi) ...[
                const SizedBox(height: 8),
                _buildKotaPicker(loc),
              ],
              const SizedBox(height: 16),
              sectionTitle('Detail Lokasi', Icons.place_outlined),
              const SizedBox(height: 8),
              _buildLocCard(children: [
                _buildLocRow('Nama Lokasi', namaLokasi,
                    editable: _isManualMode,
                    onTap: _isManualMode
                        ? () => _navigateToEdit('locationName',
                            'Edit Nama Lokasi', loc.locationName,
                            isNumeric: false)
                        : null),
                _buildLocRow('Bujur (Longitude)', longitudeStr,
                    editable: _isManualMode,
                    onTap: _isManualMode
                        ? () => _navigateToEdit(
                            'longitude', 'Longitude', loc.longitude.toString())
                        : null),
                _buildLocRow('Lintang (Latitude)', latitudeStr,
                    editable: _isManualMode,
                    onTap: _isManualMode
                        ? () => _navigateToEdit(
                            'latitude', 'Latitude', loc.latitude.toString())
                        : null),
                _buildLocRow('Elevasi', elevasiStr,
                    editable: _isManualMode,
                    onTap: _isManualMode
                        ? () => _navigateToEdit('elevation', 'Edit Elevasi',
                            loc.elevation.toStringAsFixed(0),
                            allowNegative: false)
                        : null),
                _buildLocRow('Zona Waktu', timezoneStr,
                    editable: _isManualMode,
                    isLast: true,
                    onTap: _isManualMode
                        ? () => _navigateToEdit('timezone', 'Edit Time Zone',
                            loc.timezoneOffset.toString())
                        : null),
              ]),

              _groupDivider(),

              // ── GROUP 2: PETA LOKASI ───────────────────────────
              _groupHeader(
                'Peta Lokasi',
                subtitle: 'Seret penanda merah atau ketuk peta untuk mengubah '
                    'lokasi secara manual.',
                accentColor: green,
              ),
              _buildMapSection(loc),
              const SizedBox(height: 16),
              infoBox(
                'Perubahan lokasi lewat peta akan langsung memperbarui '
                'waktu salat.',
                Colors.blue,
              ),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMapSection(LocationProvider location) {
    // TV: peta Google Maps tidak bisa dioperasikan dengan remote (fokus D-pad
    // terjebak di dalam peta). Cukup kotak pencarian lokasi.
    if (DeviceProfile.isTv) {
      return LocationSearchBox(onSearchComplete: () {});
    }
    if (!location.ready) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.green.shade200, width: 2),
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[200],
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: green),
              const SizedBox(height: 8),
              Text('Menunggu lokasi...',
                  style: TextStyle(
                      fontFamily: 'Poppins', fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        LocationSearchBox(
          onSearchComplete: () {
            _mapController?.animateCamera(
              CameraUpdate.newLatLngZoom(
                LatLng(location.latitude, location.longitude),
                15,
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Container(
          height: 220,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.green.shade300, width: 2),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08), blurRadius: 8),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              GoogleMap(
                onMapCreated: (c) => _mapController = c,
                initialCameraPosition: CameraPosition(
                  target: LatLng(location.latitude, location.longitude),
                  zoom: 14,
                ),
                zoomGesturesEnabled: true,
                zoomControlsEnabled: true,
                scrollGesturesEnabled: true,
                rotateGesturesEnabled: true,
                tiltGesturesEnabled: true,
                compassEnabled: true,
                mapToolbarEnabled: false,
                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                markers: {
                  Marker(
                    markerId: const MarkerId('loc'),
                    position: LatLng(location.latitude, location.longitude),
                    infoWindow: InfoWindow(
                      title: location.locationName,
                      snippet: '${location.elevation.toStringAsFixed(0)} mdpl',
                    ),
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueRed),
                    draggable: true,
                    onDragEnd: (pos) async {
                      await context
                          .read<LocationProvider>()
                          .setManualLocation(pos.latitude, pos.longitude);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(
                              '📍 Lokasi diperbarui: ${location.locationName}',
                              style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12,
                                  color: Colors.white)),
                          backgroundColor: green,
                          duration: const Duration(seconds: 2),
                        ));
                      }
                    },
                  ),
                },
                onTap: (pos) async {
                  await context
                      .read<LocationProvider>()
                      .setManualLocation(pos.latitude, pos.longitude);
                  _mapController
                      ?.animateCamera(CameraUpdate.newLatLngZoom(pos, 16));
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(
                          '📍 Lokasi diubah: ${location.locationName}',
                          style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: Colors.white)),
                      backgroundColor: green,
                      duration: const Duration(seconds: 2),
                    ));
                  }
                },
              ),
              Positioned(
                top: 6,
                left: 6,
                right: 6,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 4),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: Colors.red, size: 14),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          location.locationName,
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.black),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: green, borderRadius: BorderRadius.circular(6)),
          child: const Text(
            'Ketuk peta atau seret penanda merah untuk mengubah lokasi',
            style: TextStyle(fontSize: 10, color: Colors.white),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildKotaPicker(LocationProvider loc) {
    final query = _searchQuery.toLowerCase();
    final filtered = query.isEmpty
        ? daftarKota
        : daftarKota
            .where((k) =>
                k.nama.toLowerCase().contains(query) ||
                k.provinsi.toLowerCase().contains(query))
            .toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              color: green,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: const Text('Pilih Kota',
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                style: const TextStyle(
                    fontFamily: 'Poppins', fontSize: 12, color: Colors.black87),
                decoration: InputDecoration(
                  hintText: 'Cari kota atau provinsi...',
                  hintStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: Color(0xFFAAAAAA)),
                  prefixIcon: const Icon(Icons.search,
                      color: Color(0xFF888888), size: 16),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close,
                              size: 14, color: Color(0xFF888888)),
                          onPressed: () => setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          }),
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 6),
                  filled: true,
                  fillColor: const Color(0xFFF5F5F5),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: green, width: 1.5)),
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE0E0E0)),
            SizedBox(
              height: 180,
              child: filtered.isEmpty
                  ? const Center(
                      child: Text('Kota tidak ditemukan',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: Color(0xFFAAAAAA))))
                  : ListView.builder(
                      padding: EdgeInsets.zero,
                      physics: const ClampingScrollPhysics(),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final kota = filtered[i];
                        final terpilih = loc.selectedKotaNama == kota.nama;
                        return InkWell(
                          onTap: () => context
                              .read<LocationProvider>()
                              .setKotaDariList(kota),
                          child: Container(
                            decoration: BoxDecoration(
                              color: terpilih
                                  ? const Color(0xFFE8F5E9)
                                  : Colors.transparent,
                              border: const Border(
                                  bottom: BorderSide(color: Color(0xFFEEEEEE))),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            child: Row(children: [
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: terpilih
                                          ? green
                                          : const Color(0xFFAAAAAA),
                                      width: 2),
                                  color: terpilih ? green : Colors.transparent,
                                ),
                                child: terpilih
                                    ? const Center(
                                        child: CircleAvatar(
                                            radius: 2.5,
                                            backgroundColor: Colors.white))
                                    : null,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(kota.displayName,
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 12,
                                      fontWeight: terpilih
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      color: terpilih
                                          ? Colors.black87
                                          : const Color(0xFF555555),
                                    )),
                              ),
                              Text(
                                '${kota.elevation.toStringAsFixed(0)} mdpl',
                                style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 10,
                                    color: Color(0xFFAAAAAA)),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToEdit(String fieldKey, String title, String currentValue,
      {bool isNumeric = true, bool allowNegative = true}) async {
    final loc = context.read<LocationProvider>();
    if (fieldKey == 'latitude' || fieldKey == 'longitude') {
      final initialValue =
          fieldKey == 'latitude' ? loc.latitude : loc.longitude;
      final result = await Navigator.push<double>(
          context,
          MaterialPageRoute(
              builder: (_) => DmsPickerPage(
                  title: title,
                  fieldKey: fieldKey,
                  initialValue: initialValue)));
      if (!mounted || result == null) return;
      if (fieldKey == 'latitude') {
        loc.setManualLatitude(result);
      } else {
        loc.setManualLongitude(result);
      }
      setState(() {});
      return;
    }
    final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) => EditFieldPage(
                title: title,
                fieldKey: fieldKey,
                initialValue: currentValue,
                isNumeric: isNumeric,
                allowNegative: allowNegative)));
    if (mounted && saved == true) setState(() {});
  }

  Widget _buildLocCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      // Material transparan: highlight fokus remote & ripple InkWell
      // digambar di atas latar putih, bukan tertutup olehnya.
      child: Material(
        type: MaterialType.transparency,
        child: Column(children: children),
      ),
    );
  }

  Widget _buildLocRow(String label, String value,
      {bool isLast = false, bool editable = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: isLast
              ? null
              : const Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
        ),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Expanded(
            flex: 4,
            child: Text(label,
                style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: Colors.black87)),
          ),
          Expanded(
            flex: 6,
            child: Row(children: [
              Expanded(
                child: Text(value,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: editable ? green : const Color(0xFF555555),
                    )),
              ),
              const SizedBox(width: 4),
              Icon(
                editable ? Icons.edit : Icons.lock_outline,
                color: editable ? green : Colors.grey.shade400,
                size: 14,
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// 5. SALAT
//    Group 1: Pengaturan Umum (koreksi elevasi, DST, notifikasi)
//    Group 2: Metode Perhitungan (versi Subuh/Isya, ihtiyath)
//    Group 3: Kalender & Arah Kiblat
// ══════════════════════════════════════════════════════════════════

class DisplaySalatPage extends StatefulWidget {
  final DisplayConfig config;
  const DisplaySalatPage({super.key, required this.config});

  @override
  State<DisplaySalatPage> createState() => _DisplaySalatPageState();
}

class _DisplaySalatPageState extends State<DisplaySalatPage>
    with SettingsHelpersMixin {
  late DisplayConfig _cfg;

  @override
  void initState() {
    super.initState();
    _cfg = widget.config;
  }

  @override
  Widget build(BuildContext context) {
    return CategoryScaffold(
      title: 'Salat',
      icon: Icons.tune_outlined,
      getConfig: () => _cfg,
      body: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── GROUP 1: PENGATURAN UMUM ───────────────────────
              _groupHeader('Pengaturan Umum', accentColor: green),
              switchTile(
                'Koreksi Ketinggian Tempat',
                'Sesuaikan waktu salat dengan elevasi lokasi',
                Icons.terrain_outlined,
                settings.useElevationCorrection,
                (v) => settings.setElevationCorrection(v),
              ),
              switchTile(
                'Daylight Saving Time (DST)',
                'Tambah 1 jam untuk negara yang menerapkan DST',
                Icons.access_time_outlined,
                settings.useDST,
                (v) => settings.setUseDST(v),
              ),
              switchTile(
                'Notifikasi Waktu Salat',
                'Aktifkan adzan dan notifikasi waktu salat',
                Icons.notifications_outlined,
                settings.notifikasiEnabled,
                (v) => settings.setNotifikasiEnabled(v),
              ),

              _groupDivider(),

              // ── GROUP 2: METODE PERHITUNGAN ────────────────────
              _groupHeader('Metode Perhitungan', accentColor: green),
              sectionTitle('Versi Waktu Subuh & Isya', Icons.mosque_outlined),
              const SizedBox(height: 8),
              _buildVersiSalatPicker(settings),
              const SizedBox(height: 20),
              sectionTitle(
                  'Ihtiyath Waktu Salat (menit)', Icons.more_time_outlined),
              const SizedBox(height: 4),
              infoBox(
                  'Nilai positif = mundur, nilai negatif = maju. '
                  'Syuruk biasanya bernilai negatif (-2).',
                  Colors.orange),
              const SizedBox(height: 8),
              _buildIhtiyathPicker(settings),

              _groupDivider(),

              // ── GROUP 3: KALENDER & ARAH KIBLAT ────────────────
              _groupHeader('Kalender & Arah Kiblat', accentColor: green),
              sectionTitle('Kalender Hijriah', Icons.calendar_month_outlined),
              const SizedBox(height: 8),
              _buildRadioGroup(
                options: {
                  'IR MABIMS (Kemenag RI, PERSIS, NU)':
                      'IR MABIMS (Kemenag RI, PERSIS, NU)',
                  'IR Turki/KHGT (Muhamadiyah)': 'IR Turki/KHGT (Muhamadiyah)',
                },
                selected: settings.kalender,
                onChanged: (v) => settings.setKalender(v),
              ),
              const SizedBox(height: 20),
              sectionTitle('Arah Kiblat', Icons.explore_outlined),
              const SizedBox(height: 8),
              _buildRadioGroup(
                options: {
                  'Spherical Trigonometri': 'Spherical Trigonometri',
                  'Ellipsoid': 'Ellipsoid',
                  'Vincenty': 'Vincenty',
                },
                selected: settings.kiblat,
                onChanged: (v) => settings.setKiblat(v),
              ),
              const SizedBox(height: 8),
              infoBox(
                'Pengaturan lokasi (koordinat, timezone, elevasi) ada di tab Lokasi.',
                Colors.blue,
              ),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }

  Widget _buildVersiSalatPicker(SettingsProvider settings) {
    const opsi = {
      'Persatuan Islam': 'Persatuan Islam',
      'Kemenag RI': 'Kemenag RI',
      'Nahdlatul Ulama': 'Nahdlatul Ulama',
      'Muhammadiyah': 'Muhammadiyah',
      'Egyptian General Authority of Survey':
          'Egyptian General Authority of Survey',
      'Islamic Society of North America': 'Islamic Society of North America',
      'Muslim World League': 'Muslim World League',
      'Univ. of Islamic Science, Karachi':
          'University of Islamic Sience, Karachi',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: opsi.entries.map((e) {
          final selected = settings.versiSalat == e.value;
          return InkWell(
            onTap: () => settings.setVersiSalat(e.value),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? green : Colors.grey.shade400,
                      width: 2,
                    ),
                    color: selected ? green : Colors.transparent,
                  ),
                  child: selected
                      ? const Center(
                          child: CircleAvatar(
                              radius: 4, backgroundColor: Colors.white))
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(e.key,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.normal,
                        color: selected ? green : Colors.black87,
                      )),
                ),
              ]),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildIhtiyathPicker(SettingsProvider settings) {
    const waktuList = [
      {'key': 'Subuh', 'label': 'Subuh'},
      {'key': 'Syuruq', 'label': 'Syuruq'},
      {'key': 'Zuhur', 'label': 'Zuhur'},
      {'key': 'Asar', 'label': 'Asar'},
      {'key': 'Magrib', 'label': 'Magrib'},
      {'key': 'Isya', 'label': 'Isya'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: waktuList.asMap().entries.map((entry) {
          final i = entry.key;
          final waktuKey = entry.value['key']!;
          final waktuLabel = entry.value['label']!;
          final nilai = settings.ihtiyath[waktuKey] ?? 2;
          final isLast = i == waktuList.length - 1;

          return Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(children: [
                  Expanded(
                    child: Text(waktuLabel,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        )),
                  ),
                  StepperBtn(
                    icon: Icons.remove,
                    onTap: () => settings.setIhtiyath(waktuKey, nilai - 1),
                  ),
                  Container(
                    width: 44,
                    alignment: Alignment.center,
                    child: Text(
                      '$nilai',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: nilai < 0 ? Colors.orange : green,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  StepperBtn(
                    icon: Icons.add,
                    onTap: () => settings.setIhtiyath(waktuKey, nilai + 1),
                  ),
                ]),
              ),
              if (!isLast)
                Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: Colors.grey.shade100),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRadioGroup({
    required Map<String, String> options,
    required String selected,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: options.entries.map((e) {
          final isSelected = selected == e.value;
          return InkWell(
            onTap: () => onChanged(e.value),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? green : Colors.grey.shade400,
                      width: 2,
                    ),
                    color: isSelected ? green : Colors.transparent,
                  ),
                  child: isSelected
                      ? const Center(
                          child: CircleAvatar(
                              radius: 4, backgroundColor: Colors.white))
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(e.key,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.normal,
                        color: isSelected ? green : Colors.black87,
                      )),
                ),
              ]),
            ),
          );
        }).toList(),
      ),
    );
  }
}
