// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/display_settings_shared.dart
// Helper & widget yang dipakai bersama oleh semua halaman kategori
// pengaturan display (Tampilan, Konten, Teks Berjalan, Lokasi, Salat)
// dan halaman grid menu.
// ═══════════════════════════════════════════════════════════════════

import 'dart:io';
import 'package:flutter/material.dart';

import 'models/display_config.dart';

const Color kDisplaySettingsGreen = Color(0xFF0F3D24);
const Color kDisplaySettingsGold = Color(0xFFC9A54C);

/// Mixin berisi helper widget yang dipakai berulang di tiap halaman
/// kategori (judul section, kotak info, switch tile, dst).
mixin SettingsHelpersMixin<T extends StatefulWidget> on State<T> {
  Color get green => kDisplaySettingsGreen;
  Color get gold => kDisplaySettingsGold;

  Widget sectionTitle(String title, IconData icon) => Row(children: [
        Icon(icon, size: 18, color: green),
        const SizedBox(width: 8),
        Text(title,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: green,
            )),
      ]);

  Widget infoBox(String msg, MaterialColor color) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.shade200),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: color.shade600, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(msg,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: color.shade700,
                  )),
            ),
          ],
        ),
      );

  Widget optCard(
      String label, IconData icon, bool selected, VoidCallback onTap) {
    return TvTappable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? green.withValues(alpha: 0.1) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? green : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(children: [
          Icon(icon, color: selected ? green : Colors.grey, size: 20),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: selected ? green : Colors.grey,
                fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
              )),
        ]),
      ),
    );
  }

  Widget switchTile(String title, String subtitle, IconData icon, bool value,
      ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: green, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: green.withValues(alpha: 0.7),
                    )),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: Colors.grey.shade500,
                    )),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(value: value, onChanged: onChanged, activeThumbColor: green),
        ],
      ),
    );
  }

  // Switch tanpa subtitle wajib (dipakai di tab Lokasi)
  Widget switchTileSimple(String title, String subtitle, IconData icon,
      bool value, ValueChanged<bool> onChanged) {
    return switchTile(title, subtitle, icon, value, onChanged);
  }

  InputDecoration inputDecor(String hint) => InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(color: Colors.grey.shade400, fontFamily: 'Poppins'),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: green, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      );

  Widget statusBanner(
      {required Color color, BoxBorder? border, required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(8), border: border),
      child: child,
    );
  }
}

/// Scaffold dasar untuk tiap halaman kategori: AppBar hijau dengan judul
/// + tombol back yang SELALU mengembalikan [config] terkini ke caller
/// (grid menu), baik lewat tombol back maupun gesture/hardware back.
/// Tidak ada tombol SIMPAN di sini — penyimpanan ke disk dilakukan secara
/// global di halaman grid menu.
class CategoryScaffold extends StatelessWidget {
  final String title;
  final IconData icon;
  final DisplayConfig Function() getConfig;
  final Widget body;

  const CategoryScaffold({
    super.key,
    required this.title,
    required this.icon,
    required this.getConfig,
    required this.body,
  });

  void _back(BuildContext context) {
    Navigator.pop(context, getConfig());
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, getConfig());
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F5EE),
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _back(context),
          ),
          title: Row(children: [
            Icon(icon, size: 20, color: kDisplaySettingsGold),
            const SizedBox(width: 10),
            Text(title,
                style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontWeight: FontWeight.w700,
                    fontSize: 21)),
          ]),
          backgroundColor: kDisplaySettingsGreen,
          foregroundColor: const Color(0xFFF5EEDC),
          elevation: 0,
          shape: const Border(
            bottom: BorderSide(color: kDisplaySettingsGold, width: 1),
          ),
        ),
        body: body,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// STEPPER BUTTON
// ═══════════════════════════════════════════════════════════════════

class StepperBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const StepperBtn({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: kDisplaySettingsGreen.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border:
              Border.all(color: kDisplaySettingsGreen.withValues(alpha: 0.3)),
        ),
        child: Icon(icon, size: 16, color: kDisplaySettingsGreen),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// RUNNING TEXT TILE
// ═══════════════════════════════════════════════════════════════════

class RunningTextTile extends StatelessWidget {
  final RunningTextItem item;
  final int index;
  final int totalItems;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit, onDelete;
  final VoidCallback? onMoveUp, onMoveDown;

  const RunningTextTile({
    super.key,
    required this.item,
    required this.index,
    required this.totalItems,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    this.onMoveUp,
    this.onMoveDown,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.aktif
              ? kDisplaySettingsGreen.withValues(alpha: 0.3)
              : Colors.grey.shade200,
        ),
      ),
      child: ListTile(
        leading: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onMoveUp,
              child: Icon(Icons.keyboard_arrow_up,
                  color: onMoveUp != null
                      ? kDisplaySettingsGreen
                      : Colors.grey.shade300,
                  size: 20),
            ),
            InkWell(
              onTap: onMoveDown,
              child: Icon(Icons.keyboard_arrow_down,
                  color: onMoveDown != null
                      ? kDisplaySettingsGreen
                      : Colors.grey.shade300,
                  size: 20),
            ),
          ],
        ),
        title: Text(item.teks,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: item.aktif ? Colors.black87 : Colors.grey,
            )),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Switch(
              value: item.aktif,
              onChanged: onToggle,
              activeThumbColor: kDisplaySettingsGreen),
          IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: kDisplaySettingsGreen, size: 18),
              onPressed: onEdit),
          IconButton(
              icon: Icon(Icons.delete_outline,
                  color: Colors.red.shade400, size: 18),
              onPressed: onDelete),
        ]),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// CONTENT SLIDE TILE (Kata Mutiara / Video / Gambar di Panel Konten)
// ═══════════════════════════════════════════════════════════════════

class ContentSlideTile extends StatelessWidget {
  final ContentSlideItem item;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit, onDelete;

  const ContentSlideTile({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final title = switch (item.type) {
      ContentSlideType.teks => item.teks ?? '',
      ContentSlideType.video => item.judulVideo?.trim().isNotEmpty == true
          ? item.judulVideo!
          : (item.videoUrl ?? ''),
      ContentSlideType.gambar => 'Gambar',
      ContentSlideType.berita => item.judulBerita ?? 'Berita PERSIS',
      ContentSlideType.petugas => 'Petugas Salat',
    };

    final subtitle = switch (item.type) {
      ContentSlideType.teks => item.sumber,
      ContentSlideType.video =>
        '${item.videoUrl ?? ''} · ${(item.videoDurationSeconds / 60).round()} menit',
      ContentSlideType.gambar =>
        '${(item.imageDurationSeconds / 60).round()} menit tampil',
      ContentSlideType.berita => null,
      ContentSlideType.petugas => null,
    };

    final isGambarDenganPreview =
        item.type == ContentSlideType.gambar && item.imagePath != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.aktif
              ? kDisplaySettingsGreen.withValues(alpha: 0.3)
              : Colors.grey.shade200,
        ),
      ),
      child: ListTile(
        leading: isGambarDenganPreview
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(item.imagePath!),
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: kDisplaySettingsGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(item.type.icon,
                        color: kDisplaySettingsGreen, size: 18),
                  ),
                ),
              )
            : Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kDisplaySettingsGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(item.type.icon,
                    color: kDisplaySettingsGreen, size: 18),
              ),
        title: Text(title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: item.aktif ? Colors.black87 : Colors.grey,
            )),
        subtitle: (subtitle ?? '').trim().isEmpty
            ? null
            : Text(subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: Colors.grey.shade500)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Switch(
              value: item.aktif,
              onChanged: onToggle,
              activeThumbColor: kDisplaySettingsGreen),
          IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: kDisplaySettingsGreen, size: 18),
              onPressed: onEdit),
          IconButton(
              icon: Icon(Icons.delete_outline,
                  color: Colors.red.shade400, size: 18),
              onPressed: onDelete),
        ]),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// TV TAPPABLE — pengganti GestureDetector yang bisa difokuskan remote
// ═══════════════════════════════════════════════════════════════════

/// Area yang bisa diketuk (sentuh) sekaligus dipilih dengan remote D-pad
/// (fokus + OK). Saat difokuskan lewat remote/keyboard, garis emas digambar
/// DI ATAS child, sehingga tetap terlihat walau child berlatar solid.
class TvTappable extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;
  final BorderRadius borderRadius;

  const TvTappable({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  @override
  State<TvTappable> createState() => _TvTappableState();
}

class _TvTappableState extends State<TvTappable> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      mouseCursor: SystemMouseCursors.click,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          foregroundDecoration: _focused
              ? BoxDecoration(
                  borderRadius: widget.borderRadius,
                  border: Border.all(color: kDisplaySettingsGold, width: 3),
                )
              : null,
          child: widget.child,
        ),
      ),
    );
  }
}
