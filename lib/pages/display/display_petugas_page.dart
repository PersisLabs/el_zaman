// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/display_petugas_page.dart
//
// Pengaturan "Imam & Khatib": imam salat lima waktu (tetap per waktu)
// dan jadwal petugas Jumat per tanggal (khatib, imam, muadzin, tema).
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'display_settings_shared.dart';
import 'models/display_config.dart';

/// Tema terang untuk isi halaman & dialognya (tema aplikasi gelap, jadi
/// teks bawaan putih tidak terbaca di atas latar krem halaman pengaturan).
final ThemeData _temaTerang = ThemeData(
  useMaterial3: true,
  fontFamily: 'Poppins',
  colorScheme: ColorScheme.fromSeed(
    seedColor: kDisplaySettingsGreen,
    brightness: Brightness.light,
  ),
);

class DisplayPetugasPage extends StatefulWidget {
  final DisplayConfig config;
  const DisplayPetugasPage({super.key, required this.config});

  @override
  State<DisplayPetugasPage> createState() => _DisplayPetugasPageState();
}

class _DisplayPetugasPageState extends State<DisplayPetugasPage>
    with SettingsHelpersMixin {
  late DisplayConfig _cfg;
  late final Map<String, TextEditingController> _imamCtrl;

  @override
  void initState() {
    super.initState();
    _cfg = widget.config;
    _imamCtrl = {
      for (final w in waktuImamRawatib)
        w: TextEditingController(text: _cfg.imamRawatib[w] ?? ''),
    };
  }

  @override
  void dispose() {
    for (final c in _imamCtrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  DisplayConfig _currentConfig() => _cfg.copyWith(imamRawatib: {
        for (final MapEntry(:key, :value) in _imamCtrl.entries)
          if (value.text.trim().isNotEmpty) key: value.text.trim(),
      });

  /// Jumat berikutnya yang belum punya jadwal (untuk isian baru).
  DateTime _jumatBerikutnyaKosong() {
    final now = DateTime.now();
    var t = DateTime(now.year, now.month, now.day);
    while (t.weekday != DateTime.friday) {
      t = t.add(const Duration(days: 1));
    }
    final terisi = _cfg.jadwalJumat.map((e) => e.tanggal).toSet();
    while (terisi.contains(t)) {
      t = t.add(const Duration(days: 7));
    }
    return t;
  }

  Future<void> _editJumat([PetugasJumat? lama]) async {
    final hasil = await showDialog<PetugasJumat>(
      context: context,
      builder: (_) => Theme(
          data: _temaTerang,
          child: _JumatDialog(
            awal: lama ??
                PetugasJumat(
                    id: const Uuid().v4(), tanggal: _jumatBerikutnyaKosong()),
          )),
    );
    if (hasil == null) return;
    final daftar = [
      for (final p in _cfg.jadwalJumat)
        if (p.id != hasil.id) p,
      hasil,
    ]..sort((a, b) => a.tanggal.compareTo(b.tanggal));
    setState(() => _cfg = _cfg.copyWith(jadwalJumat: daftar));
  }

  void _hapusJumat(PetugasJumat p) {
    setState(() => _cfg = _cfg.copyWith(jadwalJumat: [
          for (final e in _cfg.jadwalJumat)
            if (e.id != p.id) e
        ]));
  }

  void _hapusYangLewat() {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    setState(() => _cfg = _cfg.copyWith(jadwalJumat: [
          for (final e in _cfg.jadwalJumat)
            if (!e.tanggal.isBefore(hariIni)) e
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final adaLewat = _cfg.jadwalJumat.any((e) => e.tanggal.isBefore(hariIni));

    return CategoryScaffold(
      title: 'Imam & Khatib',
      icon: Icons.record_voice_over_outlined,
      getConfig: _currentConfig,
      body: Theme(
        data: _temaTerang,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            switchTile(
              'Tampilkan di Layar',
              'Slide petugas, nama imam saat iqamah, dan khatib saat Jumat',
              Icons.visibility_outlined,
              _cfg.petugasAktif,
              (v) => setState(() => _cfg = _cfg.copyWith(petugasAktif: v)),
            ),
            const SizedBox(height: 16),
            sectionTitle('Petugas Jumat', Icons.event_outlined),
            const SizedBox(height: 8),
            if (_cfg.jadwalJumat.isEmpty)
              infoBox(
                  'Belum ada jadwal. Tambahkan khatib & imam untuk Jumat '
                  'mendatang; layar menampilkannya sepekan sebelumnya.',
                  Colors.blue)
            else
              for (final p in _cfg.jadwalJumat)
                _JumatTile(
                  petugas: p,
                  lewat: p.tanggal.isBefore(hariIni),
                  onEdit: () => _editJumat(p),
                  onHapus: () => _hapusJumat(p),
                ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(
                onPressed: () => _editJumat(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Jadwal Jumat'),
                style: FilledButton.styleFrom(backgroundColor: green),
              ),
              if (adaLewat)
                OutlinedButton.icon(
                  onPressed: _hapusYangLewat,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: const Text('Hapus yang sudah lewat'),
                  style: OutlinedButton.styleFrom(foregroundColor: green),
                ),
            ]),
            const SizedBox(height: 24),
            sectionTitle('Imam Salat Lima Waktu', Icons.mosque_outlined),
            const SizedBox(height: 8),
            for (final w in waktuImamRawatib)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: _imamCtrl[w],
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Imam $w',
                    hintText: 'Kosongkan bila tidak ada imam tetap',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            infoBox(
                'Imam Zuhur di hari Jumat memakai imam dari jadwal Jumat. '
                'Isian ini juga bisa diubah dari HP lewat menu Atur dari HP.',
                Colors.amber),
          ],
        ),
      ),
    );
  }
}

class _JumatTile extends StatelessWidget {
  final PetugasJumat petugas;
  final bool lewat;
  final VoidCallback onEdit;
  final VoidCallback onHapus;

  const _JumatTile({
    required this.petugas,
    required this.lewat,
    required this.onEdit,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final p = petugas;
    final rincian = [
      if (p.khatib.isNotEmpty) 'Khatib: ${p.khatib}',
      if (p.imam.isNotEmpty) 'Imam: ${p.imam}',
      if (p.muadzin.isNotEmpty) 'Muadzin: ${p.muadzin}',
    ].join('\n');
    return Opacity(
      opacity: lewat ? 0.5 : 1,
      child: Card(
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade300),
        ),
        child: ListTile(
          onTap: onEdit,
          title: Text(
            formatTanggalPanjang(p.tanggal) + (lewat ? ' (lewat)' : ''),
            style: const TextStyle(
                fontFamily: 'Poppins', fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            [rincian, if (p.tema.isNotEmpty) '“${p.tema}”']
                .where((e) => e.isNotEmpty)
                .join('\n'),
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 12.5),
          ),
          isThreeLine: true,
          trailing: IconButton(
            tooltip: 'Hapus',
            icon: const Icon(Icons.delete_outline),
            onPressed: onHapus,
          ),
        ),
      ),
    );
  }
}

class _JumatDialog extends StatefulWidget {
  final PetugasJumat awal;
  const _JumatDialog({required this.awal});

  @override
  State<_JumatDialog> createState() => _JumatDialogState();
}

class _JumatDialogState extends State<_JumatDialog> {
  late DateTime _tanggal = widget.awal.tanggal;
  late final _khatib = TextEditingController(text: widget.awal.khatib);
  late final _imam = TextEditingController(text: widget.awal.imam);
  late final _muadzin = TextEditingController(text: widget.awal.muadzin);
  late final _tema = TextEditingController(text: widget.awal.tema);

  @override
  void dispose() {
    for (final c in [_khatib, _imam, _muadzin, _tema]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final t = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      selectableDayPredicate: (d) => d.weekday == DateTime.friday,
      helpText: 'Pilih hari Jumat',
      builder: (_, child) => Theme(data: _temaTerang, child: child!),
    );
    if (t != null) setState(() => _tanggal = t);
  }

  Widget _field(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Petugas Jumat'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(formatTanggalPanjang(_tanggal)),
            trailing:
                TextButton(onPressed: _pilihTanggal, child: const Text('Ubah')),
          ),
          _field(_khatib, 'Khatib'),
          _field(_imam, 'Imam'),
          _field(_muadzin, 'Muadzin (opsional)'),
          _field(_tema, 'Tema khutbah (opsional)'),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        ListenableBuilder(
          listenable: Listenable.merge([_khatib, _imam]),
          builder: (context, _) => FilledButton(
            // Minimal khatib atau imam terisi.
            onPressed: _khatib.text.trim().isEmpty && _imam.text.trim().isEmpty
                ? null
                : () => Navigator.pop(
                      context,
                      widget.awal.copyWith(
                        tanggal: _tanggal,
                        khatib: _khatib.text.trim(),
                        imam: _imam.text.trim(),
                        muadzin: _muadzin.text.trim(),
                        tema: _tema.text.trim(),
                      ),
                    ),
            child: const Text('Simpan'),
          ),
        ),
      ],
    );
  }
}
