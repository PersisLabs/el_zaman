<p align="center">
  <img src="assets/images/el_zaman_logo.png" alt="Logo el-Zaman" width="120">
</p>

<h1 align="center">el-Zaman</h1>

<p align="center">
  <em>Smart and Modern Islamic Timekeeping</em><br>
  Jam Masjid Digital — Dewan Hisab dan Rukyat PP Persatuan Islam
</p>

<p align="center">
  <a href="https://github.com/PersisLabs/el_zaman/actions/workflows/build-apk.yml"><img src="https://github.com/PersisLabs/el_zaman/actions/workflows/build-apk.yml/badge.svg" alt="Build APK"></a>
  <img src="https://img.shields.io/badge/Flutter-3.50.4-02569B?logo=flutter" alt="Flutter 3.50.4">
  <img src="https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white" alt="Android">
</p>

---

**el-Zaman** adalah aplikasi jam masjid digital berbasis Flutter. Aplikasi ini menampilkan
jam, kalender Masehi & Hijriah, dan jadwal waktu salat berdasarkan lokasi masjid dengan
perhitungan **hisab hakiki**, serta info astronomi, pengumuman, dan konten dakwah yang
tampil bergantian. Cocok dipasang di TV atau tablet di masjid, dalam orientasi landscape
maupun portrait.

## Screenshot

**Template Klasik** — tema Dark Masjid

![Template Klasik](docs/screenshots/display_klasik.png)

**Template Sidebar & Jam Analog** — tema Green PERSIS

![Template Sidebar & Jam Analog](docs/screenshots/display_sidebar.png)

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/display_portrait.png" alt="Mode portrait" width="240"><br><sub>Mode portrait — tema Navy Islamic</sub></td>
    <td align="center"><img src="docs/screenshots/settings.png" alt="Halaman pengaturan" width="240"><br><sub>Halaman pengaturan</sub></td>
    <td align="center"><img src="docs/screenshots/tampilan.png" alt="Pengaturan tampilan" width="240"><br><sub>Pengaturan tampilan</sub></td>
  </tr>
</table>

## Fitur

- **Waktu salat** Subuh, Syuruk, Duha, Zuhur, Asar, Magrib, Isya, dan Akhir Isya, dihitung
  dari koordinat, zona waktu, dan elevasi masjid (package [`persis_times`](https://pub.dev/packages/persis_times)).
- **Jam & kalender** Masehi dan Hijriah, dengan hitung mundur menjelang waktu salat berikutnya.
- **Azan & iqamah**: layar penuh saat azan, hitung mundur iqamah yang bisa diatur per waktu
  salat, hitung mundur khutbah Jumat, serta notifikasi dan suara azan.
- **Panel info astronomi** yang tampil bergantian: bayangan kiblat, Rashdul Qiblat, posisi
  Matahari & Bulan, info gerhana, dan hitung mundur hari besar Islam.
- **Panel konten media**: kata mutiara, hadits/ayat Al-Qur'an, video (YouTube atau URL),
  gambar, dan berita harian otomatis dari persis.or.id.
- **Teks berjalan** untuk pengumuman di bagian bawah layar.
- **Tampilan yang bisa diatur**: orientasi landscape/portrait, dua template layout (Klasik
  serta Sidebar & Jam Analog), empat tema warna (Dark Masjid, Green PERSIS, Navy Islamic,
  Purple Royal), dan background warna tema atau foto masjid.
- **Lokasi** dari GPS, pencarian lokasi, atau input koordinat manual.
- **Tiga bahasa**: Indonesia, Inggris, dan Arab.

## Prasyarat

| Kebutuhan | Versi |
|---|---|
| Flutter | 3.50.4 (Dart 3.14) |
| JDK | 17 atau lebih baru |
| Android SDK | compileSdk 37 |
| Android Gradle Plugin | 9.5.3 (Gradle 9.9.4) |

## Konfigurasi API Key

API key disimpan di file `.env` (tidak ikut di-commit). Sebelum build:

```bash
cp .env.example .env
```

Lalu isi nilainya:

| Variabel | Kegunaan |
|---|---|
| `TIMEZONE_API_KEY` | [TimezoneDB](https://timezonedb.com), untuk menentukan zona waktu dari koordinat |
| `GOOGLE_PLACES_API_KEY` | Google Places API, untuk pencarian lokasi |
| `GOOGLE_MAPS_API_KEY` | Google Maps SDK for Android, untuk peta pemilihan lokasi masjid |

`GOOGLE_MAPS_API_KEY` dibaca oleh `android/app/build.gradle.kts` dan dimasukkan ke
`AndroidManifest.xml` saat build.

> [!IMPORTANT]
> File `.env` ikut dikemas ke dalam APK, jadi key-nya tetap bisa dibaca dari aplikasi.
> Batasi setiap key di Google Cloud Console berdasarkan package name
> (`com.dhr.elzaman.el_zaman`) dan SHA-1 sertifikat penandatangan.

## Menjalankan & Build

```bash
flutter pub get
flutter run                    # jalankan di device/emulator
flutter build apk --debug      # APK debug
flutter build apk --release    # APK release
```

Hasil build ada di `build/app/outputs/flutter-apk/`.

> [!NOTE]
> Build release saat ini masih ditandatangani dengan debug key.

## CI/CD

- **Build APK** (`.github/workflows/build-apk.yml`) berjalan setiap ada push ke `main`, pull
  request, atau dijalankan manual. Workflow ini membuat `.env` dari repository secrets
  (`TIMEZONE_API_KEY`, `GOOGLE_PLACES_API_KEY`, `GOOGLE_MAPS_API_KEY`), membangun APK
  release, lalu meng-upload-nya sebagai artifact selama 14 hari.
- **Dependabot** (`.github/dependabot.yml`) memeriksa update dependency `pub`, `gradle`, dan
  GitHub Actions setiap hari pukul 05.00 WIB.

## Struktur Project

```
lib/
├── l10n/        # terjemahan (id, en, ar)
├── pages/
│   ├── display/ # layar jam masjid: template, zona, panel, pengaturan
│   └── home_page/
├── providers/   # state: lokasi, pengaturan, navigasi
├── services/    # notifikasi azan, kalender Hijriah, pencarian lokasi
├── theme/
└── utils/       # konstanta & daftar kota
```

## Catatan

- `android/gradle.properties` berisi `android.r8.proguardAndroidTxt.disallowed=false`
  karena `flutter_inappwebview_android` 1.1.3 belum kompatibel dengan AGP 9. Hapus baris ini
  setelah plugin tersebut merilis versi stabil yang kompatibel.
- Untuk iOS, `youtube_player_flutter` 11 mewajibkan Swift Package Manager dan iOS 15+.
