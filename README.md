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

**Layar Minimalis** (bawaan): kartu putih di atas foto masjid, strip info bergiliran, dan kotak
kanan untuk gerhana yang terlihat serta berita persis.or.id

![Layar Minimalis](docs/screenshots/display_klasik.png)

**Template Sidebar & Jam Analog**: tema Terang (Gading), foto bawaan Masjid Tropis

![Template Sidebar & Jam Analog](docs/screenshots/display_sidebar.png)

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/display_portrait.png" alt="Mode portrait" width="240"><br><sub>Mode portrait</sub></td>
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
- **Suara azan dari TV**: azan berkumandang otomatis dari speaker TV saat masuk waktu salat,
  bisa dipilih per waktu, diatur volumenya, dan diganti dengan rekaman azan sendiri
  (termasuk azan Subuh terpisah), plus bunyi tanda saat hitung mundur iqamah selesai.
- **Atur dari HP**: semua pengaturan layar bisa diubah dari browser HP/laptop di Wi-Fi yang
  sama, termasuk mengunggah gambar slide dan foto latar dari galeri HP, tanpa remote TV.
- **Strip info falak** yang bergiliran di atas jadwal: bayangan kiblat hari ini, arah kiblat
  masjid, Rashdul Qiblat & antipoda Ka'bah, hitung mundur Awal Ramadhan, Idul Fitri, dan Idul
  Adha, gerhana yang tidak terlihat dari lokasi masjid, terbit/transit/terbenam Bulan, serta
  posisi Bulan & Matahari (azimut, tinggi, asensiorekta, deklinasi).
- **Kotak kanan**: gerhana bulan/matahari yang terlihat dari lokasi masjid lengkap dengan
  waktu kontaknya, lalu berita dan konten lain bergiliran. Bila kosong, kotak disembunyikan.
- **Panel konten media**: kata mutiara, hadits/ayat Al-Qur'an, video (YouTube atau URL),
  gambar, dan berita terbaru dari persis.or.id (foto, judul, ringkasan, dan kode QR ke
  artikelnya; bergiliran tiap slide, tetap tampil dari cache saat internet putus).
- **Teks berjalan** untuk pengumuman di bagian bawah layar.
- **Imam & khatib**: jadwal petugas Jumat per tanggal (khatib, imam, muadzin, tema khutbah) dan
  imam salat lima waktu. Tampil sebagai slide sepekan sebelum Jumat, dan nama imam/khatib
  muncul di layar azan, iqamah, serta hitung mundur khutbah. Bisa diisi dari aplikasi atau HP.
- **Mudah dibaca dari jauh**: jam dan jadwal salat besar di kartu putih kontras tinggi, waktu
  salat berikutnya ditandai blok hijau lengkap dengan hitung mundurnya.
- **Tampilan yang bisa diatur**: orientasi landscape/portrait, dua template layout (Minimalis
  sebagai bawaan, serta Sidebar & Jam Analog dengan lima tema warna), dan latar warna tema,
  tiga foto masjid bawaan, atau foto masjid sendiri.
- **Lokasi** dari GPS, pencarian lokasi, atau input koordinat manual.
- **Tiga bahasa**: Indonesia, Inggris, dan Arab.

Foto latar bawaan berasal dari Unsplash (Unsplash License); kreditnya ada di
[docs/KREDIT_FOTO.md](docs/KREDIT_FOTO.md).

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
| `PERSIS_API_TOKEN` | Token API CMS persis.or.id (`POST /api/login`) untuk slide berita. Pakai akun khusus yang hanya bisa membaca. Bila kosong, slide berita memakai tangkapan layar beranda persis.or.id |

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

### Signing release

APK release ditandatangani keystore tetap supaya update bisa dipasang di atas versi lama
tanpa uninstall (dan tanpa kehilangan pengaturan masjid). Gradle membaca
`android/key.properties` (gitignored):

```properties
storeFile=/path/ke/el_zaman-release.jks
storePassword=...
keyAlias=el_zaman
keyPassword=...
```

Tanpa file ini build release memakai debug key (hanya untuk uji coba).

> [!WARNING]
> Simpan cadangan keystore dan password-nya di tempat aman. Kalau hilang, update aplikasi
> tidak bisa dipasang di atas versi yang sudah terpasang; semua TV harus uninstall dulu.

## Android TV (mode kiosk)

Aplikasi siap dipasang di Android TV: tampil di launcher TV (dengan banner), bisa
dioperasikan dengan remote D-pad, layar tidak mati/screensaver selama aplikasi tampil, dan
orientasi dikunci landscape.

**Remote:** di layar jadwal, tekan **OK** (atau Enter/Menu) untuk membuka pengaturan. Di
halaman pengaturan, pindah dengan tombol arah dan pilih dengan OK.

**Lokasi:** TV tidak punya GPS, jadi di TV GPS tidak dijalankan dan sumber lokasi bawaannya
**daftar kota**. Atur di **Lokasi**: pilih kota, cari nama lokasi, atau isi koordinat masjid
secara manual.

**Margin layar:** TV lama memotong tepi gambar (overscan). Di **Tampilan → Margin Layar TV**
pilih *Tanpa*, *Kecil (2,5%)* (bawaan), atau *Standar (5%)* sampai jam dan tepi jadwal
terlihat utuh.

**Atur dari HP:** mengetik dengan remote itu repot, jadi TV menjalankan panel pengaturan
kecil di jaringan lokal (port 8080). Buka **Pengaturan → Atur dari HP** di TV, sambungkan HP
ke Wi-Fi yang sama, lalu pindai kode QR atau buka alamat yang tertera (mis.
`http://192.168.1.20:8080`) dan masukkan PIN 6 digit. Perubahan langsung tampil di layar
tanpa restart. Akses dilindungi PIN; setelah 5 kali PIN salah, perangkat tersebut dikunci
5 menit. Tekan **Buat PIN baru** bila PIN sempat tersebar. Panel tidak bisa diakses dari
internet, hanya dari jaringan lokal. Fitur ini aktif otomatis di Android TV dan bisa
dinyalakan manual di HP/tablet.

**Suara azan:** atur di **Konten → Suara Azan** (atau dari HP). Azan diputar saat masuk
waktu salat wajib selama aplikasi terbuka; tekan **OK** atau **Back** di remote untuk
menghentikannya. Pastikan volume TV tidak dibisukan. Selama suara azan dari layar aktif,
notifikasi azan dibuat senyap supaya suaranya tidak dobel.

**Pemasangan pertama** (dengan `adb` lewat jaringan; aktifkan *Developer options* →
*USB/Network debugging* di TV):

```bash
adb connect <ip-tv>:5555
adb install app-release.apk

# Izin lokasi & notifikasi (tidak ada dialog yang nyaman di TV)
adb shell pm grant com.dhr.elzaman.el_zaman android.permission.ACCESS_FINE_LOCATION
adb shell pm grant com.dhr.elzaman.el_zaman android.permission.POST_NOTIFICATIONS

# Mode kiosk: jadikan el-Zaman aplikasi beranda (HOME). TV langsung membuka
# el-Zaman saat menyala dan saat tombol Home ditekan.
adb shell cmd package set-home-activity com.dhr.elzaman.el_zaman/.MainActivity

# Cadangan bila launcher bawaan tidak bisa diganti: izinkan el-Zaman membuka
# dirinya sendiri setelah boot.
adb shell appops set com.dhr.elzaman.el_zaman SYSTEM_ALERT_WINDOW allow
```

Buka aplikasi, atur pengaturan, lalu tekan **Simpan pengaturan**. Setelah itu setiap kali TV
menyala aplikasi langsung menampilkan layar jadwal.

> **Perangkat yang disarankan: STB Android generik** (AOSP, tanpa sertifikasi Google TV).
> Mode kiosk di atas ditujukan untuk perangkat seperti ini. Di **Android TV / Google TV
> bersertifikasi Google** (diuji di Android TV 14), launcher bawaan tidak bisa diganti sebagai
> HOME, walaupun sudah dinonaktifkan. Izin *tampil di atas aplikasi lain* juga dicabut setiap
> kali perangkat menyala ulang. Di perangkat seperti itu, buka el-Zaman manual setelah TV menyala.
> Cek setelah perintah `set-home-activity`: tekan tombol **Home** di remote. Bila yang muncul
> el-Zaman, mode kiosk berfungsi.

Untuk keluar dari mode kiosk (mis. memakai TV untuk keperluan lain):

```bash
adb shell cmd package set-home-activity <paket-launcher-bawaan>/<activity>
# atau hapus aplikasinya: adb uninstall com.dhr.elzaman.el_zaman
```

## CI/CD

- **Build APK** (`.github/workflows/build-apk.yml`) berjalan setiap ada push ke `main`, pull
  request, atau dijalankan manual. Workflow ini membuat `.env` dari repository secrets
  (`TIMEZONE_API_KEY`, `GOOGLE_PLACES_API_KEY`, `PERSIS_API_TOKEN`), menyiapkan keystore
  release dari secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
  `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`), membangun APK release, lalu
  meng-upload-nya sebagai artifact selama 14 hari. PR Dependabot tidak mendapat secrets
  tersebut, sehingga APK-nya ditandatangani debug key.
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
