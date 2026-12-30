// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/widgets/content_slide_panel.dart
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../models/display_config.dart';
import 'ornaments.dart';
import '../services/persis_berita_service.dart';
import '../services/persis_news_capture_service.dart';

/// Slide yang tampil saat ini sesuai pengaturan. Daftar kosong berarti
/// panel konten tidak perlu ditampilkan sama sekali.
List<ContentSlideItem> slideAktif(DisplayConfig c, DateTime now) {
  if (!c.contentSlideAktif) return const [];
  final items = c.contentSlideItems
      .where((e) => e.aktif && e.type != ContentSlideType.berita)
      .toList();
  if (c.contentSlideBeritaAktif) {
    items.add(const ContentSlideItem(
      id: '__berita_otomatis__',
      type: ContentSlideType.berita,
    ));
  }
  // Slide petugas: ada jadwal Jumat terdekat atau imam rawatib terisi.
  if (c.petugasAktif &&
      (jumatTerdekat(c.jadwalJumat, now) != null ||
          c.imamRawatib.values.any((v) => v.trim().isNotEmpty))) {
    items.add(const ContentSlideItem(
      id: '__petugas_otomatis__',
      type: ContentSlideType.petugas,
    ));
  }
  return items;
}

class ContentSlidePanel extends StatefulWidget {
  final DisplayConfig config;
  final Color foregroundColor;
  final Color accentColor;

  // ── BARU: dipanggil TEPAT SAAT rotasi internal antar-slide kembali ──
  // ke slide PERTAMA — artinya sudah menuntaskan satu putaran penuh
  // melewati semua slide aktif. Opsional (default null); kalau tidak
  // diisi, perilaku widget ini 100% sama seperti sebelumnya (termasuk
  // tetap tidak menjadwalkan Timer sama sekali kalau cuma ada 1 slide
  // — hemat resource). Dipakai oleh display_page.dart untuk
  // menyelaraskan urutan tampil dengan InfoPanel (lihat
  // _buildLandscapeSidebarJam).
  final VoidCallback? onCycleComplete;

  /// Layar Minimalis: slide tanpa bingkai emas & tanpa bayangan teks,
  /// karena sudah berada di dalam kartu putih (lihat KotakKanan).
  final bool minimalis;

  const ContentSlidePanel({
    super.key,
    required this.config,
    this.foregroundColor = Colors.white,
    this.accentColor = const Color(0xFFC49A2A),
    this.onCycleComplete,
    this.minimalis = false,
  });

  @override
  State<ContentSlidePanel> createState() => _ContentSlidePanelState();
}

class _ContentSlidePanelState extends State<ContentSlidePanel> {
  late List<ContentSlideItem> _slides;
  int _index = 0;
  Timer? _timer;

  PersisNewsCaptureResult? _newsResult;
  bool _newsLoading = false;

  // Berita dari API persis.or.id (bila PERSIS_API_TOKEN ada). Tiap kali
  // slide berita tampil, berita berikutnya yang ditampilkan.
  List<BeritaPersis> _berita = const [];
  int _beritaIdx = 0;
  DateTime? _beritaDicek;

  @override
  void initState() {
    super.initState();
    _slides = _buildActiveSlides();
    _maybeLoadNews();
    _scheduleNext();
  }

  @override
  void didUpdateWidget(covariant ContentSlidePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newSlides = _buildActiveSlides();
    final durationChanged = oldWidget.config.slideDurationSeconds !=
        widget.config.slideDurationSeconds;
    if (newSlides.length != _slides.length || durationChanged) {
      setState(() {
        _slides = newSlides;
        _index = 0;
      });
      _scheduleNext();
    } else {
      _slides = newSlides;
    }
    _maybeLoadNews();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<ContentSlideItem> _buildActiveSlides() =>
      slideAktif(widget.config, DateTime.now());

  int _durationForSlide(ContentSlideItem slide) {
    if (slide.type == ContentSlideType.video) {
      return slide.videoDurationSeconds;
    }
    if (slide.type == ContentSlideType.gambar) {
      return slide.imageDurationSeconds;
    }
    return widget.config.slideDurationSeconds;
  }

  void _scheduleNext() {
    _timer?.cancel();

    if (_slides.isEmpty) {
      // ── Tidak ada slide sama sekali. Kalau ada pemanggil yang ──
      // menunggu satu "putaran" selesai (mis. sequencer InfoPanel↔
      // ContentSlidePanel), beri tahu instan supaya tidak macet
      // menunggu selamanya.
      if (widget.onCycleComplete != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onCycleComplete?.call();
        });
      }
      return;
    }

    if (_slides.length <= 1 && widget.onCycleComplete == null) {
      // ── Perilaku ASLI: cuma 1 slide & tidak ada yang perlu ──
      // diberi tahu → tidak usah dijadwalkan ulang sama sekali
      // (hemat Timer/rebuild yang tidak perlu).
      return;
    }

    final current = _slides[_index % _slides.length];
    _timer = Timer(Duration(seconds: _durationForSlide(current)), () {
      if (!mounted) return;
      // ── Hitung index berikutnya DULU, supaya kita tahu persis ──
      // kapan rotasi "kembali ke awal" (nextIndex == 0) — momen satu
      // putaran penuh selesai. Berlaku juga untuk kasus 1 slide saja
      // (nextIndex selalu 0 → tetap "menyelesaikan putaran" setiap
      // durasinya, supaya sequencer bisa lanjut ke panel berikutnya).
      // Segarkan daftar slide: jadwal petugas bergantung tanggal (slide
      // Jumat hilang sendiri setelah Jumatnya lewat).
      final segar = _buildActiveSlides();
      if (segar.isEmpty) {
        setState(() => _slides = segar);
        widget.onCycleComplete?.call();
        return;
      }
      final nextIndex = (_index + 1) % segar.length;
      // Maju ke berita berikutnya SETELAH slide berita selesai tampil,
      // supaya putaran pertama dimulai dari berita paling baru.
      final tadiBerita = _index < _slides.length &&
          _slides[_index].type == ContentSlideType.berita;
      setState(() {
        if (tadiBerita && _berita.isNotEmpty) _beritaIdx++;
        _slides = segar;
        _index = nextIndex;
      });
      if (nextIndex == 0) {
        widget.onCycleComplete?.call();
      }
      _scheduleNext();
    });
  }

  Future<void> _maybeLoadNews() async {
    if (!widget.config.contentSlideAktif) return;
    if (!widget.config.contentSlideBeritaAktif) return;

    final api = PersisBeritaService.instance;
    if (api.aktif) {
      // Dipanggil tiap rebuild (tiap detik) → batasi pengecekan; service
      // sendiri menyegarkan dari server paling sering tiap 1 jam.
      final now = DateTime.now();
      if (_beritaDicek != null &&
          now.difference(_beritaDicek!) < const Duration(minutes: 10)) {
        return;
      }
      _beritaDicek = now;
      final daftar = await api.ambil();
      if (!mounted) return;
      if (daftar.isNotEmpty) {
        if (!identical(daftar, _berita)) {
          // Ada berita baru → mulai lagi dari yang paling baru.
          final adaBaru = daftar.first.id != _berita.firstOrNull?.id;
          setState(() {
            _berita = daftar;
            if (adaBaru) _beritaIdx = 0;
          });
        }
        return;
      }
      // API gagal & belum ada cache → cadangan: screenshot beranda.
    }

    if (_newsLoading) return;
    setState(() => _newsLoading = true);
    final result = await PersisNewsCaptureService.instance.getTodaysCapture();
    if (!mounted) return;
    setState(() {
      _newsResult = result;
      _newsLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_slides.isEmpty) return const SizedBox.shrink();
    final slide = _slides[_index % _slides.length];

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: Padding(
        key: ValueKey('${slide.id}_$_index'),
        padding: const EdgeInsets.all(16),
        child: switch (slide.type) {
          ContentSlideType.teks => _buildTeksSlide(slide),
          ContentSlideType.video => _buildVideoSlide(slide),
          ContentSlideType.berita => _berita.isNotEmpty
              ? _buildBeritaApiSlide(_berita[_beritaIdx % _berita.length])
              : _buildBeritaSlide(),
          ContentSlideType.gambar => _buildGambarSlide(slide),
          ContentSlideType.petugas => _buildPetugasSlide(),
        },
      ),
    );
  }

  // ── Slide: Teks / Kata Mutiara ────────────────────────────────

  Widget _buildTeksSlide(ContentSlideItem item) {
    final shadow = _bayangTeks();
    final teks = item.teks ?? '';
    final sumber = (item.sumber ?? '').trim();
    // Teks beraksara Arab (ayat/hadis) ditampilkan RTL & lebih besar.
    final isArab = RegExp(r'[\u0600-\u06FF]').hasMatch(teks);
    final dir = isArab ? TextDirection.rtl : TextDirection.ltr;
    final baseSize = isArab ? 30.0 : 24.0;
    final lineHeight = isArab ? 1.9 : 1.55;
    final textColor = widget.foregroundColor == Colors.white
        ? Iluminasi.ivory
        : widget.foregroundColor;
    final textScaler = MediaQuery.textScalerOf(context);
    const padH = 32.0, padV = 22.0;

    // Kutipan dibingkai seperti halaman mushaf: bintang segi delapan di
    // atas, garis emas, teks serif, lalu sumber di bawah garis.
    return LayoutBuilder(builder: (context, outer) {
      final maxW = math.min(outer.maxWidth, 680.0) - padH * 2;
      final maxH = outer.maxHeight - padV * 2;

      // Ukuran font dicari agar kutipan muat utuh di panel: teks dibungkus
      // ke lebih banyak baris dengan font yang tetap terbaca, bukan dipotong
      // atau diperkecil seluruhnya. Ornamen ikut diskalakan.
      double tinggiUntuk(double f) {
        final s = f / baseSize;
        final tp = TextPainter(
          text: TextSpan(
            text: teks,
            style: TextStyle(
                fontFamily: Iluminasi.serif, fontSize: f, height: lineHeight),
          ),
          textAlign: TextAlign.center,
          textDirection: dir,
          textScaler: textScaler,
        )..layout(maxWidth: math.max(1, maxW));
        final ornamen =
            (12 + 16 + (sumber.isNotEmpty ? 16 + 1 + 8 + 17 * 1.4 : 0)) * s;
        final h = tp.height + ornamen;
        tp.dispose();
        return h;
      }

      var f = baseSize;
      if (maxW > 0 && maxH > 0) {
        while (f > 12 && tinggiUntuk(f) > maxH) {
          f -= 1;
        }
      }
      final s = f / baseSize;

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: _bingkai(
            fill: widget.config.theme.isLight
                ? Iluminasi.kartuZamrud
                : Colors.black.withValues(alpha: 0.5),
            padding: const EdgeInsets.fromLTRB(padH, padV, padH, padV),
            // Pengaman terakhir: bila tetap tidak muat (panel sangat kecil),
            // perkecil sisanya alih-alih memotong teks.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: math.max(1, maxW),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 200 * s,
                      child: GoldRule(
                        starSize: 12 * s,
                        color: widget.accentColor.withValues(alpha: 0.9),
                      ),
                    ),
                    SizedBox(height: 16 * s),
                    Text(
                      teks,
                      textAlign: TextAlign.center,
                      textDirection: dir,
                      style: TextStyle(
                        fontFamily: Iluminasi.serif,
                        fontSize: f,
                        color: textColor,
                        height: lineHeight,
                        shadows: shadow,
                      ),
                    ),
                    if (sumber.isNotEmpty) ...[
                      SizedBox(height: 16 * s),
                      SizedBox(
                        width: 120 * s,
                        child: GoldRule(
                          star: false,
                          color: widget.accentColor.withValues(alpha: 0.6),
                        ),
                      ),
                      SizedBox(height: 8 * s),
                      Text(
                        sumber,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: Iluminasi.serif,
                          fontSize: 17 * s,
                          fontWeight: FontWeight.w700,
                          color: widget.accentColor,
                          shadows: shadow,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  // ── Slide: Video ──────────────────────────────────────────────
  // Routing: YouTube → YoutubePlayerWidget (bypass error 150-154)
  //          Lainnya → InAppWebView

  Widget _buildVideoSlide(ContentSlideItem item) {
    final url = item.videoUrl?.trim() ?? '';
    if (url.isEmpty) return const SizedBox.shrink();

    final videoId = YoutubePlayerController.convertUrlToId(url);

    if (videoId != null) {
      // ── YouTube: pakai youtube_player_flutter ──────────────────
      return _YoutubeSlide(
        key: ValueKey(videoId),
        videoId: videoId,
        judulVideo: item.judulVideo,
        accentColor: widget.accentColor,
      );
    } else {
      // ── Video langsung (mp4, dll.): pakai InAppWebView ─────────
      return _DirectVideoSlide(
        key: ValueKey(url),
        url: url,
        judulVideo: item.judulVideo,
      );
    }
  }

  // ── Slide: Gambar ─────────────────────────────────────────────
  // File lokal hasil ImagePicker (galeri), diatur di pengaturan
  // Konten → Panel Konten → tombol "Gambar". Durasi tampil per item
  // memakai item.imageDurationSeconds (lihat _durationForSlide),
  // pola yang sama seperti slide Video.

  Widget _buildGambarSlide(ContentSlideItem item) {
    final shadow = _bayangTeks();
    final path = item.imagePath?.trim();

    if (path == null || path.isEmpty) {
      return Center(
        child: Text(
          'Gambar tidak tersedia.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: widget.foregroundColor.withValues(alpha: 0.9),
              shadows: shadow),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        File(path),
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => Center(
          child: Text(
            'Gagal memuat gambar.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: widget.foregroundColor,
                shadows: shadow),
          ),
        ),
      ),
    );
  }

  // ── Slide: Berita Harian PERSIS ───────────────────────────────

  // ── Slide: Petugas salat (khatib & imam) ──────────────────────
  Widget _buildPetugasSlide() {
    final c = widget.config;
    final now = DateTime.now();
    final jumat = jumatTerdekat(c.jadwalJumat, now);
    final imam = [
      for (final w in waktuImamRawatib)
        if ((c.imamRawatib[w] ?? '').trim().isNotEmpty) (w, c.imamRawatib[w]!),
    ];
    final ink = widget.foregroundColor == Colors.white
        ? Iluminasi.ivory
        : widget.foregroundColor;
    final aksen = widget.accentColor;

    Widget judul(String t, String? sub) => Column(children: [
          Text(t,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Iluminasi.serif,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: aksen,
                height: 1.2,
              )),
          if (sub != null)
            Text(sub,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: Iluminasi.sans,
                    fontSize: 13,
                    color: ink.withValues(alpha: 0.75))),
          const SizedBox(height: 8),
          SizedBox(
              width: 160,
              child:
                  GoldRule(starSize: 8, color: aksen.withValues(alpha: 0.9))),
          const SizedBox(height: 10),
        ]);

    Widget baris(String peran, String nama, {double besar = 24}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [
            Text(peran,
                style: TextStyle(
                  fontFamily: Iluminasi.sans,
                  fontSize: 12.5,
                  letterSpacing: 0.4,
                  color: ink.withValues(alpha: 0.7),
                )),
            Text(nama,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: Iluminasi.serif,
                  fontSize: besar,
                  fontWeight: FontWeight.w700,
                  color: ink,
                  height: 1.2,
                )),
          ]),
        );

    final kolom = <Widget>[];
    if (jumat != null) {
      final hariIni = DateTime(now.year, now.month, now.day);
      kolom.add(Column(mainAxisSize: MainAxisSize.min, children: [
        judul(
          'Petugas Jumat',
          jumat.tanggal == hariIni
              ? 'Hari ini · ${formatTanggalPanjang(jumat.tanggal)}'
              : formatTanggalPanjang(jumat.tanggal),
        ),
        if (jumat.khatib.trim().isNotEmpty)
          baris('Khatib', jumat.khatib, besar: 30),
        if (jumat.imam.trim().isNotEmpty) baris('Imam', jumat.imam),
        if (jumat.muadzin.trim().isNotEmpty) baris('Muadzin', jumat.muadzin),
        if (jumat.tema.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('“${jumat.tema.trim()}”',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Iluminasi.serif,
                fontSize: 18,
                fontStyle: FontStyle.italic,
                color: ink.withValues(alpha: 0.9),
              )),
        ],
      ]));
    }
    if (imam.isNotEmpty) {
      kolom.add(Column(mainAxisSize: MainAxisSize.min, children: [
        judul('Imam Salat', null),
        for (final (w, n) in imam)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 74,
                child: Text(w,
                    style: TextStyle(
                      fontFamily: Iluminasi.sans,
                      fontSize: 14,
                      color: aksen,
                      fontWeight: FontWeight.w600,
                    )),
              ),
              Text(n,
                  style: TextStyle(
                    fontFamily: Iluminasi.serif,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  )),
            ]),
          ),
      ]));
    }
    if (kolom.isEmpty) return const SizedBox.shrink();

    return Center(
      child: _bingkai(
        fill: c.theme.isLight
            ? Iluminasi.kartuZamrud
            : Colors.black.withValues(alpha: 0.5),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, k) in kolom.indexed) ...[
                if (i > 0)
                  Container(
                    width: 1,
                    height: 180,
                    margin: const EdgeInsets.symmetric(horizontal: 36),
                    color: Iluminasi.gold.withValues(alpha: 0.4),
                  ),
                k,
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Shadow> _bayangTeks() =>
      widget.minimalis ? const [] : _readableTextShadow();

  /// Bingkai emas iluminasi; di layar Minimalis cukup padding saja.
  Widget _bingkai({
    required Color fill,
    required EdgeInsetsGeometry padding,
    required Widget child,
  }) {
    if (widget.minimalis) return Padding(padding: padding, child: child);
    return IlluminatedFrame(
      color: Iluminasi.gold,
      radius: 4,
      fill: fill,
      padding: padding,
      child: child,
    );
  }

  // ── Slide: Berita dari API persis.or.id ───────────────────────
  Widget _buildBeritaApiSlide(BeritaPersis b) {
    final ink = widget.foregroundColor == Colors.white
        ? Iluminasi.ivory
        : widget.foregroundColor;
    final aksen = widget.accentColor;
    final t = b.terbit;
    const bulan = [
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
    final tanggal = t == null ? '' : '${t.day} ${bulan[t.month - 1]} ${t.year}';

    Widget foto({bool penuh = false}) {
      final path = b.gambarPath;
      final cadangan = Container(
        color: Iluminasi.hijau,
        alignment: Alignment.center,
        child: Image.asset('assets/images/el_zaman_logo.png',
            width: 72, errorBuilder: (_, __, ___) => const SizedBox()),
      );
      final gambar = path == null
          ? cadangan
          : Image.file(File(path),
              fit: BoxFit.cover,
              cacheWidth: 960,
              errorBuilder: (_, __, ___) => cadangan);
      if (penuh) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox.expand(child: gambar),
        );
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: path == null
              ? cadangan
              : Image.file(File(path),
                  fit: BoxFit.cover,
                  cacheWidth: 960,
                  errorBuilder: (_, __, ___) => cadangan),
        ),
      );
    }

    Widget teks(double s, {bool ringkas = false}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              if (b.kategori.isNotEmpty)
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 10 * s, vertical: 3 * s),
                  decoration: BoxDecoration(
                    color: aksen,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(b.kategori,
                      style: TextStyle(
                        fontFamily: Iluminasi.sans,
                        fontSize: 12 * s,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF231A06),
                      )),
                ),
              if (b.kategori.isNotEmpty) SizedBox(width: 10 * s),
              Flexible(
                child: Text(tanggal,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: Iluminasi.sans,
                        fontSize: 13 * s,
                        color: ink.withValues(alpha: 0.75))),
              ),
            ]),
            SizedBox(height: 10 * s),
            Text(b.judul,
                maxLines: ringkas ? 2 : 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: Iluminasi.serif,
                  fontSize: 26 * s,
                  fontWeight: FontWeight.w700,
                  color: ink,
                  height: 1.25,
                )),
            if (!ringkas && b.ringkasan.isNotEmpty) ...[
              SizedBox(height: 8 * s),
              Text(b.ringkasan,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: Iluminasi.sans,
                    fontSize: 13.5 * s,
                    height: 1.45,
                    color: ink.withValues(alpha: 0.8),
                  )),
            ],
          ],
        );

    Widget qr(double s) => Row(mainAxisSize: MainAxisSize.min, children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Baca selengkapnya',
                  style: TextStyle(
                      fontFamily: Iluminasi.sans,
                      fontSize: 11.5 * s,
                      color: ink.withValues(alpha: 0.7))),
              Text('persis.or.id',
                  style: TextStyle(
                      fontFamily: Iluminasi.serif,
                      fontSize: 16 * s,
                      fontWeight: FontWeight.w700,
                      color: aksen)),
            ],
          ),
          SizedBox(width: 10 * s),
          Container(
            padding: EdgeInsets.all(4 * s),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
            ),
            child: QrImageView(
              data: b.url,
              size: 74 * s,
              padding: EdgeInsets.zero,
              eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square, color: Iluminasi.hijau),
              dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Iluminasi.hijau),
            ),
          ),
        ]);

    return _bingkai(
      fill: widget.config.theme.isLight
          ? Iluminasi.kartuZamrud
          : Colors.black.withValues(alpha: 0.55),
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(builder: (context, c) {
        // Skala isi mengikuti tinggi panel (portrait/HP lebih kecil).
        final s = (c.maxHeight / 300).clamp(0.6, 1.25);
        // Kotak sempit (layar Minimalis) → foto di atas, teks di bawah.
        final lebar = c.maxWidth > c.maxHeight * 1.3 && c.maxWidth > 520;
        if (!lebar) {
          return Column(children: [
            Expanded(child: foto(penuh: true)),
            SizedBox(height: 10 * s),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: teks(s, ringkas: true)),
              SizedBox(width: 10 * s),
              Container(
                padding: EdgeInsets.all(3 * s),
                color: Colors.white,
                child: QrImageView(
                  data: b.url,
                  size: 64 * s,
                  padding: EdgeInsets.zero,
                  eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square, color: Iluminasi.hijau),
                  dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Iluminasi.hijau),
                ),
              ),
            ]),
          ]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(flex: 5, child: foto()),
            SizedBox(width: 18 * s),
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: teks(s),
                    ),
                  ),
                  Align(alignment: Alignment.centerRight, child: qr(s)),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildBeritaSlide() {
    final shadow = _bayangTeks();

    if (_newsLoading && _newsResult == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: widget.accentColor),
            ),
            const SizedBox(height: 10),
            Text('Memuat berita PERSIS...',
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: widget.foregroundColor.withValues(alpha: 0.9),
                    shadows: shadow)),
          ],
        ),
      );
    }

    final result = _newsResult;
    if (result == null) {
      return Center(
        child: Text(
          'Berita PERSIS tidak tersedia saat ini.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: widget.foregroundColor.withValues(alpha: 0.9),
              shadows: shadow),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Judul dalam kapsul pekat agar tetap terbaca di atas foto latar.
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: widget.config.theme.isLight
                  ? Iluminasi.kartuZamrud
                  : Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: Iluminasi.gold.withValues(alpha: 0.6), width: 0.8),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.newspaper_outlined,
                  color: Iluminasi.goldLight, size: 15),
              const SizedBox(width: 6),
              const Text('Berita persis.or.id hari ini',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Iluminasi.ivory,
                  )),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(
              result.imageFile,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Center(
                child: Text(
                  result.judulBerita ?? 'Gagal memuat gambar berita.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      color: widget.foregroundColor,
                      shadows: shadow),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// YOUTUBE SLIDE — pakai youtube_player_flutter
// ═══════════════════════════════════════════════════════════════════

class _YoutubeSlide extends StatefulWidget {
  final String videoId;
  final String? judulVideo;
  final Color accentColor;

  const _YoutubeSlide({
    super.key,
    required this.videoId,
    this.judulVideo,
    required this.accentColor,
  });

  @override
  State<_YoutubeSlide> createState() => _YoutubeSlideState();
}

class _YoutubeSlideState extends State<_YoutubeSlide> {
  late YoutubePlayerController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = YoutubePlayerController(
      params: const YoutubePlayerParams(
        mute: true, // wajib mute agar autoplay bekerja di Android
        loop: true,
        showControls: false,
        showFullscreenButton: false,
        enableCaption: false,
      ),
    )
      // Satu video di-loop dengan memuatnya sebagai playlist berisi 1 item
      // (loadPlaylist langsung memutar video).
      ..loadPlaylist(list: [widget.videoId]);
  }

  @override
  void dispose() {
    _ctrl.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          // ── Background hitam untuk area di luar video ─────────────
          Positioned.fill(
            child: Container(color: Colors.black),
          ),

          // ── Player — ukuran natural 16:9, tengah vertikal ─────────
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: YoutubePlayer(
                  controller: _ctrl,
                  aspectRatio: 16 / 9,
                  autoFullScreen: false,
                  enableFullScreenOnVerticalDrag: false,
                  // Tanpa overlay kontrol: tampilkan video saja
                  builder: (context, player, controller) => player,
                ),
              ),
            ),
          ),

          // ── Overlay hitam penutup header YouTube ──────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 52,
            child: Container(color: Colors.black),
          ),

          // ── Label judul slide di bawah (opsional) ─────────────────
          if ((widget.judulVideo ?? '').trim().isNotEmpty)
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  widget.judulVideo!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// DIRECT VIDEO SLIDE — InAppWebView untuk URL non-YouTube (mp4, dll.)
// ═══════════════════════════════════════════════════════════════════

class _DirectVideoSlide extends StatelessWidget {
  final String url;
  final String? judulVideo;

  const _DirectVideoSlide({super.key, required this.url, this.judulVideo});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          Positioned.fill(
            child: InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(url)),
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                mediaPlaybackRequiresUserGesture: false,
                transparentBackground: true,
                disableHorizontalScroll: true,
                disableVerticalScroll: true,
                supportZoom: false,
                allowsInlineMediaPlayback: true,
                userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
                    'AppleWebKit/537.36 (KHTML, like Gecko) '
                    'Chrome/124.0.0.0 Safari/537.36',
              ),
            ),
          ),
          if ((judulVideo ?? '').trim().isNotEmpty)
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  judulVideo!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

List<Shadow> _readableTextShadow({double intensity = 1.0}) => [
      Shadow(
          color: Colors.black.withValues(alpha: 0.55 * intensity),
          offset: const Offset(-0.6, -0.6),
          blurRadius: 1.5),
      Shadow(
          color: Colors.black.withValues(alpha: 0.55 * intensity),
          offset: const Offset(0.6, -0.6),
          blurRadius: 1.5),
      Shadow(
          color: Colors.black.withValues(alpha: 0.55 * intensity),
          offset: const Offset(-0.6, 0.6),
          blurRadius: 1.5),
      Shadow(
          color: Colors.black.withValues(alpha: 0.55 * intensity),
          offset: const Offset(0.6, 0.6),
          blurRadius: 1.5),
      Shadow(
        color: Colors.black.withValues(alpha: 0.45 * intensity),
        offset: const Offset(0, 1.5),
        blurRadius: 5,
      ),
    ];
