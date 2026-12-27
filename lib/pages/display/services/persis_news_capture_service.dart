// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/services/persis_news_capture_service.dart
// DESKRIPSI: Capture screenshot judul berita harian dari persis.or.id
//   menggunakan HeadlessInAppWebView (flutter_inappwebview).
//   Hasil capture (gambar PNG + judul) disimpan ke disk & cache
//   sehari sekali agar tidak membebani perangkat display yang nyala 24 jam.
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

class PersisNewsCaptureResult {
  final File imageFile;
  final String? judulBerita;
  final DateTime capturedAt;

  const PersisNewsCaptureResult({
    required this.imageFile,
    required this.judulBerita,
    required this.capturedAt,
  });
}

/// Service singleton untuk mengambil screenshot kartu berita teratas
/// di halaman beranda persis.or.id, sekali per hari.
///
/// Cara kerja:
/// 1. Buka https://persis.or.id di [HeadlessInAppWebView] (tidak tampil di UI).
/// 2. Tunggu halaman selesai render, lalu cari elemen kartu berita
///    teratas (artikel pertama) lewat JS, ambil bounding box-nya.
/// 3. `takeScreenshot()` dengan rect sesuai bounding box tersebut.
/// 4. Simpan PNG ke file lokal + judul berita ke cache di memori.
///
/// Catatan: hasil capture di-cache per-hari (bukan per-sesi) supaya
/// tidak melakukan fetch+render halaman web berulang kali selagi
/// display menyala terus-menerus.
class PersisNewsCaptureService {
  PersisNewsCaptureService._();
  static final PersisNewsCaptureService instance = PersisNewsCaptureService._();

  static const String _newsUrl = 'https://persis.or.id';

  PersisNewsCaptureResult? _cached;
  DateTime? _cachedDate;
  Completer<PersisNewsCaptureResult?>? _inFlight;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Ambil hasil capture hari ini. Mengembalikan cache jika sudah ada
  /// dan masih di tanggal yang sama; jika belum, lakukan capture baru.
  Future<PersisNewsCaptureResult?> getTodaysCapture(
      {bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cached != null &&
        _cachedDate != null &&
        _isSameDay(_cachedDate!, now)) {
      return _cached;
    }

    // Hindari capture ganda jika dipanggil bersamaan dari beberapa widget.
    if (_inFlight != null) return _inFlight!.future;

    final completer = Completer<PersisNewsCaptureResult?>();
    _inFlight = completer;
    try {
      final result = await _capture();
      _cached = result;
      _cachedDate = DateTime.now();
      completer.complete(result);
      return result;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _inFlight = null;
    }
  }

  Future<PersisNewsCaptureResult?> _capture() async {
    HeadlessInAppWebView? headless;
    final pageLoaded = Completer<void>();

    try {
      headless = HeadlessInAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(_newsUrl)),
        initialSettings: InAppWebViewSettings(
          javaScriptEnabled: true,
        ),
        onLoadStop: (controller, url) async {
          if (!pageLoaded.isCompleted) pageLoaded.complete();
        },
        onReceivedError: (controller, request, error) {
          if (!pageLoaded.isCompleted) pageLoaded.complete();
        },
      );

      await headless.run();
      // Ukuran viewport tetap supaya hasil crop konsisten di semua device.
      await headless.setSize(const Size(1280, 900));

      await pageLoaded.future
          .timeout(const Duration(seconds: 20), onTimeout: () {});

      final controller = headless.webViewController;
      if (controller == null) return null;

      // Beri waktu tambahan agar gambar/lazy-load kartu berita teratas
      // sempat termuat sebelum di-screenshot.
      await Future.delayed(const Duration(seconds: 2));

      // Cari kartu berita teratas (artikel pertama) & ambil bounding box-nya.
      const js = r'''
        (function() {
          var anchors = Array.prototype.slice.call(
            document.querySelectorAll('a[href*="/news/read/"], a[href*="/kajian/read/"]')
          );
          for (var i = 0; i < anchors.length; i++) {
            var a = anchors[i];
            var rect = a.getBoundingClientRect();
            if (rect.width > 50 && rect.height > 50) {
              var heading = a.querySelector('h1, h2, h3');
              var title = heading ? heading.innerText : a.innerText;
              return JSON.stringify({
                title: (title || '').trim(),
                x: Math.max(0, Math.round(rect.left)),
                y: Math.max(0, Math.round(rect.top + window.scrollY)),
                width: Math.round(rect.width),
                height: Math.round(rect.height)
              });
            }
          }
          return null;
        })();
      ''';

      final jsResult = await controller.evaluateJavascript(source: js);
      if (jsResult == null) return null;

      Map<String, dynamic> data;
      if (jsResult is String) {
        if (jsResult.trim().isEmpty || jsResult == 'null') return null;
        final decoded = jsonDecode(jsResult);
        if (decoded is! Map<String, dynamic>) return null;
        data = decoded;
      } else if (jsResult is Map<String, dynamic>) {
        data = jsResult;
      } else {
        return null;
      }

      final title = (data['title'] as String?)?.trim();
      final x = (data['x'] as num?)?.toInt() ?? 0;
      final y = (data['y'] as num?)?.toInt() ?? 0;
      final width = (data['width'] as num?)?.toInt() ?? 0;
      final height = (data['height'] as num?)?.toInt() ?? 0;
      if (width <= 0 || height <= 0) return null;

      final screenshotBytes = await controller.takeScreenshot(
        screenshotConfiguration: ScreenshotConfiguration(
          rect: InAppWebViewRect(
            x: x.toDouble(),
            y: y.toDouble(),
            width: width.toDouble(),
            height: height.toDouble(),
          ),
          compressFormat: CompressFormat.PNG,
        ),
      );
      if (screenshotBytes == null) return null;

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/persis_news_today.png');
      await file.writeAsBytes(screenshotBytes, flush: true);

      return PersisNewsCaptureResult(
        imageFile: file,
        judulBerita: title,
        capturedAt: DateTime.now(),
      );
    } finally {
      await headless?.dispose();
    }
  }
}
