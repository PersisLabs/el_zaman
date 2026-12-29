// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/models/petugas.dart
//
// Jadwal petugas salat: khatib & imam Jumat per tanggal, serta imam
// salat lima waktu (tetap per waktu salat). Diisi pengurus lewat
// pengaturan aplikasi atau panel HP, ditampilkan di layar display.
// ═══════════════════════════════════════════════════════════════════

/// Waktu salat yang punya imam rawatib.
const waktuImamRawatib = ['Subuh', 'Zuhur', 'Asar', 'Magrib', 'Isya'];

/// Petugas salat Jumat untuk satu tanggal.
class PetugasJumat {
  final String id;

  /// Tanggal Jumat (hanya tanggalnya yang dipakai).
  final DateTime tanggal;
  final String khatib;
  final String imam;
  final String muadzin;

  /// Tema/judul khutbah (opsional).
  final String tema;

  PetugasJumat({
    required this.id,
    required DateTime tanggal,
    this.khatib = '',
    this.imam = '',
    this.muadzin = '',
    this.tema = '',
  }) : tanggal = DateTime(tanggal.year, tanggal.month, tanggal.day);

  PetugasJumat copyWith({
    DateTime? tanggal,
    String? khatib,
    String? imam,
    String? muadzin,
    String? tema,
  }) =>
      PetugasJumat(
        id: id,
        tanggal: tanggal ?? this.tanggal,
        khatib: khatib ?? this.khatib,
        imam: imam ?? this.imam,
        muadzin: muadzin ?? this.muadzin,
        tema: tema ?? this.tema,
      );

  /// `yyyy-MM-dd`, sama dengan nilai `<input type="date">` di panel HP.
  String get tanggalIso => '${tanggal.year.toString().padLeft(4, '0')}-'
      '${tanggal.month.toString().padLeft(2, '0')}-'
      '${tanggal.day.toString().padLeft(2, '0')}';

  bool get kosong =>
      khatib.trim().isEmpty && imam.trim().isEmpty && muadzin.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tanggal': tanggalIso,
        'khatib': khatib,
        'imam': imam,
        'muadzin': muadzin,
        'tema': tema,
      };

  /// Null bila tanggal tidak valid (data rusak dibuang, bukan crash).
  static PetugasJumat? fromJson(Map<String, dynamic> j) {
    final t = DateTime.tryParse(j['tanggal'] as String? ?? '');
    if (t == null) return null;
    String teks(String k) => (j[k] as String? ?? '').trim();
    return PetugasJumat(
      id: (j['id'] as String?)?.trim().isNotEmpty == true
          ? j['id'] as String
          : 'jumat_${t.millisecondsSinceEpoch}',
      tanggal: t,
      khatib: teks('khatib'),
      imam: teks('imam'),
      muadzin: teks('muadzin'),
      tema: teks('tema'),
    );
  }
}

/// Jadwal Jumat terdekat yang belum lewat: hari ini (bila Jumat) atau
/// dalam 6 hari ke depan. Null bila belum diisi.
PetugasJumat? jumatTerdekat(List<PetugasJumat> jadwal, DateTime now) {
  final hariIni = DateTime(now.year, now.month, now.day);
  PetugasJumat? hasil;
  for (final p in jadwal) {
    if (p.kosong) continue;
    final selisih = p.tanggal.difference(hariIni).inDays;
    if (selisih < 0 || selisih > 6) continue;
    if (hasil == null || p.tanggal.isBefore(hasil.tanggal)) hasil = p;
  }
  return hasil;
}

/// Nama imam untuk waktu salat [nama] pada [now]. Zuhur di hari Jumat
/// memakai imam dari jadwal Jumat hari itu. Null bila belum diisi.
String? imamUntuk({
  required String nama,
  required DateTime now,
  required List<PetugasJumat> jadwalJumat,
  required Map<String, String> imamRawatib,
}) {
  if (nama == 'Zuhur' && now.weekday == DateTime.friday) {
    final j = jumatTerdekat(jadwalJumat, now);
    final hariIni = DateTime(now.year, now.month, now.day);
    if (j != null && j.tanggal == hariIni && j.imam.trim().isNotEmpty) {
      return j.imam.trim();
    }
  }
  final r = imamRawatib[nama]?.trim();
  return (r == null || r.isEmpty) ? null : r;
}

const _namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Ahad'
];
const _namaBulan = [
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

/// "Jumat, 1 Januari 2027".
String formatTanggalPanjang(DateTime t) =>
    '${_namaHari[t.weekday - 1]}, ${t.day} ${_namaBulan[t.month - 1]} ${t.year}';
