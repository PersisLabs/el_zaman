// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/display_remote_page.dart
// DESKRIPSI: Halaman "Atur dari HP" — menampilkan alamat, PIN, dan QR
// untuk membuka panel pengaturan dari browser HP di Wi-Fi yang sama.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'display_settings_shared.dart';
import 'services/remote_config_server.dart';

class DisplayRemotePage extends StatefulWidget {
  const DisplayRemotePage({super.key});

  @override
  State<DisplayRemotePage> createState() => _DisplayRemotePageState();
}

class _DisplayRemotePageState extends State<DisplayRemotePage>
    with SettingsHelpersMixin {
  final _server = RemoteConfigServer.instance;
  bool? _aktif;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final aktif = await _server.isEnabled();
    if (aktif) await _server.start(); // juga menyegarkan alamat IP
    if (mounted) setState(() => _aktif = aktif);
  }

  Future<void> _setAktif(bool v) async {
    setState(() => _aktif = v);
    await _server.setEnabled(v);
  }

  Future<void> _pinBaru() async {
    await _server.buatPinBaru();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('PIN baru dibuat. HP yang sudah masuk harus memasukkan '
          'PIN baru.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5EE),
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.phonelink_setup_outlined,
              size: 20, color: kDisplaySettingsGold),
          SizedBox(width: 10),
          Text('Atur dari HP',
              style: TextStyle(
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
      body: _aktif == null
          ? const Center(child: CircularProgressIndicator())
          : ValueListenableBuilder<RemoteServerStatus>(
              valueListenable: _server.status,
              builder: (context, st, _) => ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  switchTile(
                    'Aktifkan Atur dari HP',
                    'TV menjalankan panel pengaturan yang bisa dibuka dari '
                        'browser HP/laptop di jaringan Wi-Fi yang sama',
                    Icons.wifi_tethering,
                    _aktif!,
                    _setAktif,
                  ),
                  const SizedBox(height: 12),
                  if (_aktif!) _buildIsi(st),
                ],
              ),
            ),
    );
  }

  Widget _buildIsi(RemoteServerStatus st) {
    if (st.error != null) {
      return infoBox(st.error!, Colors.red);
    }
    if (!st.aktif) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (st.urls.isEmpty) {
      return Column(children: [
        infoBox(
          'TV belum terhubung ke jaringan Wi-Fi / LAN. Sambungkan TV ke '
          'jaringan, lalu tekan "Muat ulang alamat".',
          Colors.orange,
        ),
        const SizedBox(height: 12),
        _tombol('Muat ulang alamat', Icons.refresh, _server.refreshAlamat),
      ]);
    }

    final url = st.urls.first;
    final qr = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kDisplaySettingsGold, width: 1.2),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        QrImageView(
          // PIN ikut di QR (bagian #, tidak dikirim ke server) supaya
          // HP langsung masuk tanpa mengetik.
          data: '$url/#pin=${_server.pin}',
          size: 200,
          backgroundColor: Colors.white,
          eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square, color: kDisplaySettingsGreen),
          dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: kDisplaySettingsGreen),
        ),
        const SizedBox(height: 6),
        const Text('Pindai dengan kamera HP',
            style: TextStyle(
                fontFamily: 'Poppins', fontSize: 11, color: Colors.black54)),
      ]),
    );

    final petunjuk = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _langkah('1', 'Sambungkan HP ke Wi-Fi yang sama dengan TV ini.'),
        _langkah('2', 'Pindai kode QR, atau buka alamat ini di browser:'),
        Padding(
          padding: const EdgeInsets.only(left: 34, bottom: 10),
          child: SelectableText(url,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: green,
              )),
        ),
        if (st.urls.length > 1)
          Padding(
            padding: const EdgeInsets.only(left: 34, bottom: 10),
            child: Text('Alamat lain: ${st.urls.skip(1).join('  ·  ')}',
                style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: Colors.black54)),
          ),
        _langkah('3', 'Masukkan PIN berikut:'),
        Padding(
          padding: const EdgeInsets.only(left: 34, bottom: 14),
          child: Text(
            _server.pin.replaceAllMapped(
                RegExp(r'(\d{3})(\d{3})'), (m) => '${m[1]} ${m[2]}'),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 34,
              letterSpacing: 4,
              fontWeight: FontWeight.w700,
              color: green,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _tombol('Buat PIN baru', Icons.password, _pinBaru),
          _tombol('Muat ulang alamat', Icons.refresh, _server.refreshAlamat),
        ]),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth >= 640) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                qr,
                const SizedBox(width: 28),
                Expanded(child: petunjuk),
              ],
            );
          }
          return Column(children: [
            Center(child: qr),
            const SizedBox(height: 20),
            petunjuk,
          ]);
        }),
        const SizedBox(height: 18),
        infoBox(
          'Perubahan dari HP langsung tampil di layar TV. Kode QR berisi '
          'PIN, jadi jangan biarkan halaman ini terbuka di depan umum. '
          'Buat PIN baru bila PIN sempat tersebar.',
          Colors.blue,
        ),
      ],
    );
  }

  Widget _langkah(String no, String teks) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: kDisplaySettingsGold),
            ),
            child: Text(no,
                style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: green)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(teks,
                style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: Colors.black87)),
          ),
        ]),
      );

  Widget _tombol(String label, IconData icon, Future<void> Function() onTap) =>
      OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontFamily: 'Poppins')),
        style: OutlinedButton.styleFrom(
          foregroundColor: green,
          side: BorderSide(color: green.withValues(alpha: 0.5)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
}
