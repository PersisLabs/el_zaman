# el_zaman

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Konfigurasi API Key

API key disimpan di file `.env` (tidak ikut di-commit). Sebelum build:

```bash
cp .env.example .env
```

Lalu isi nilai `TIMEZONE_API_KEY`, `GOOGLE_PLACES_API_KEY`, dan `GOOGLE_MAPS_API_KEY`.
`GOOGLE_MAPS_API_KEY` dibaca oleh `android/app/build.gradle.kts` dan dimasukkan ke `AndroidManifest.xml`.
