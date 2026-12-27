// lib/providers/settings_provider.dart
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:persis_times/persis_times.dart';

// ─── Constants ───────────────────────────────────────────────────────────────

class _SettingsKeys {
  static const elevationCorrection = 'useElevationCorrection';
  static const versiSalat = 'versiSalat';
  static const kalender = 'kalender';
  static const kiblat = 'kiblat';
  static const notifikasiEnabled = 'notifikasiEnabled';
  static const akurasiHitungan = 'akurasiHitungan'; // ✅ BARU
  static const bahasa = 'bahasa'; // ✅ BARU
  static String ihtiyath(String prayer) => 'ihtiyath_$prayer';
}

class _SettingsDefaults {
  static const elevationCorrection = false;
  static const versiSalat = 'Persatuan Islam';
  static const kalender = 'IR MABIMS (Kemenag RI, PERSIS, NU)';
  static const kiblat = 'Spherical Trigonometri';
  static const notifikasiEnabled = true;
  static const akurasiHitungan = 'Akurasi Sedang'; // ✅ BARU
  static const bahasa = 'Indonesia'; // ✅ BARU
  static const ihtiyath = <String, int>{
    'Zuhur': 2,
    'Asar': 2,
    'Magrib': 2,
    'Isya': 2,
    'Subuh': 2,
    'Syuruq': -2,
  };
}

class _SettingsValues {
  static const mabimsKeyword = 'MABIMS';
  static const turkiKeyword = 'Turki';
  static const mabimsKey = 'mabims';
  static const turkiKey = 'turki';
  static const ihtiyathKeys = [
    'Zuhur',
    'Asar',
    'Magrib',
    'Isya',
    'Subuh',
    'Syuruq'
  ];
}

// ─── SettingsProvider ────────────────────────────────────────────────────────

class SettingsProvider extends ChangeNotifier {
  // ── State ─────────────────────────────────────────────────────────────────
  SharedPreferences? _prefs;
  bool _initialized = false;

  // Koreksi Elevasi
  bool _useElevationCorrection = _SettingsDefaults.elevationCorrection;
  bool get useElevationCorrection => _useElevationCorrection;

  // Versi Waktu Salat
  String _versiSalat = _SettingsDefaults.versiSalat;
  String get versiSalat => _versiSalat;

  // Kalender Hijriah
  String _kalender = _SettingsDefaults.kalender;
  String get kalender => _kalender;

  // Metode Kiblat
  String _kiblat = _SettingsDefaults.kiblat;
  String get kiblat => _kiblat;

  // Notifikasi
  bool _notifikasiEnabled = _SettingsDefaults.notifikasiEnabled;
  bool get notifikasiEnabled => _notifikasiEnabled;

  // ✅ BARU: Akurasi Hitungan
  String _akurasiHitungan = _SettingsDefaults.akurasiHitungan;
  String get akurasiHitungan => _akurasiHitungan;

  // ✅ BARU: Bahasa
  String _bahasa = _SettingsDefaults.bahasa;
  String get bahasa => _bahasa;

  // Ihtiyath
  final Map<String, int> _ihtiyath =
      Map<String, int>.from(_SettingsDefaults.ihtiyath);
  int _ihtiyathVersion = 0;
  int get ihtiyathVersion => _ihtiyathVersion;
  Map<String, int> get ihtiyath => Map.unmodifiable(_ihtiyath);

  // ─── State: DST ────────────────────────────────────────────────────────
  bool _useDST = false;

// Getter
  bool get useDST => _useDST;

// Setter
  Future<void> setUseDST(bool value) async {
    _useDST = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('useDST', value);
    notifyListeners();
  }

  // ── Initialization ────────────────────────────────────────────────────────

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _initialized = true;
    _loadAll();
  }

  void _loadAll() {
    _useElevationCorrection =
        _prefs?.getBool(_SettingsKeys.elevationCorrection) ??
            _SettingsDefaults.elevationCorrection;
    _versiSalat = _prefs?.getString(_SettingsKeys.versiSalat) ??
        _SettingsDefaults.versiSalat;
    _kalender =
        _prefs?.getString(_SettingsKeys.kalender) ?? _SettingsDefaults.kalender;
    _kiblat =
        _prefs?.getString(_SettingsKeys.kiblat) ?? _SettingsDefaults.kiblat;
    _notifikasiEnabled = _prefs?.getBool(_SettingsKeys.notifikasiEnabled) ??
        _SettingsDefaults.notifikasiEnabled;

    // ✅ Load Akurasi Hitungan
    _akurasiHitungan = _prefs?.getString(_SettingsKeys.akurasiHitungan) ??
        _SettingsDefaults.akurasiHitungan;

    // ✅ Load Bahasa
    _bahasa =
        _prefs?.getString(_SettingsKeys.bahasa) ?? _SettingsDefaults.bahasa;

    // ✅ Load custom angles
    _customSubuhAngle = _prefs?.getDouble('customSubuhAngle') ?? -20.0;
    _customIsyaAngle = _prefs?.getDouble('customIsyaAngle') ?? -18.0;

    //Load DST
    _useDST = _prefs?.getBool('useDST') ?? false;

    for (final key in _SettingsValues.ihtiyathKeys) {
      _ihtiyath[key] = _prefs?.getInt(_SettingsKeys.ihtiyath(key)) ??
          _SettingsDefaults.ihtiyath[key]!;
    }
    notifyListeners();
  }

  // ── Public Setters ────────────────────────────────────────────────────────

  void setElevationCorrection(bool val) {
    if (_useElevationCorrection == val) return;
    _useElevationCorrection = val;
    _saveBool(_SettingsKeys.elevationCorrection, val);
    notifyListeners();
  }

  void setVersiSalat(String val) {
    if (_versiSalat == val) return;
    _versiSalat = val;
    _saveString(_SettingsKeys.versiSalat, val);
    notifyListeners();
  }

  void setKalender(String val) {
    if (_kalender == val) return;
    _kalender = val;
    _saveString(_SettingsKeys.kalender, val);
    notifyListeners();
  }

  void setKiblat(String val) {
    if (_kiblat == val) return;
    _kiblat = val;
    _saveString(_SettingsKeys.kiblat, val);
    notifyListeners();
  }

  void setNotifikasiEnabled(bool val) {
    if (_notifikasiEnabled == val) return;
    _notifikasiEnabled = val;
    _saveBool(_SettingsKeys.notifikasiEnabled, val);
    notifyListeners();
  }

  // ✅ BARU: Setter Akurasi Hitungan
  void setAkurasiHitungan(String val) {
    if (_akurasiHitungan == val) return;
    _akurasiHitungan = val;
    _saveString(_SettingsKeys.akurasiHitungan, val);
    notifyListeners();
  }

  // ✅ BARU: Setter Bahasa
  void setBahasa(String val) {
    if (_bahasa == val) return;
    _bahasa = val;
    _saveString(_SettingsKeys.bahasa, val);
    notifyListeners();
  }

  void setIhtiyath(String key, int value) {
    if (_ihtiyath[key] == value) return;
    _ihtiyath[key] = value;
    _ihtiyathVersion++;
    _saveInt(_SettingsKeys.ihtiyath(key), value);
    notifyListeners();
  }

  // ── Kalender Key Helper ───────────────────────────────────────────────────

  String get kalenderKey {
    if (_kalender.contains(_SettingsValues.mabimsKeyword)) {
      return _SettingsValues.mabimsKey;
    }
    if (_kalender.contains(_SettingsValues.turkiKeyword)) {
      return _SettingsValues.turkiKey;
    }
    return _SettingsValues.mabimsKey;
  }

  // ── Custom Prayer Method Angles ─────────────────────────────────────
  double _customSubuhAngle = -20.0; // Default: Persatuan Islam
  double _customIsyaAngle = -18.0;

  double get customSubuhAngle => _customSubuhAngle;
  double get customIsyaAngle => _customIsyaAngle;

  // ── Public Setters ─────────────────────────────────────────────────

  void setCustomSubuhAngle(double val) {
    if (_customSubuhAngle == val) return;
    _customSubuhAngle = val;
    _prefs?.setDouble('customSubuhAngle', val);
    notifyListeners();
  }

  void setCustomIsyaAngle(double val) {
    if (_customIsyaAngle == val) return;
    _customIsyaAngle = val;
    _prefs?.setDouble('customIsyaAngle', val);
    notifyListeners();
  }

  //Versi Salat Key Helper (Mapping ke library key)
  PrayerMethod get prayerMethod {
    // ✅ Handle Custom Method
    if (_versiSalat == 'Custom') {
      return PrayerMethod.custom(
        'Kriteria User', // Parameter 1: name
        _customSubuhAngle, // Parameter 2: hmSubuh (positional)
        _customIsyaAngle, // Parameter 3: hmIsya (positional)
      );
    }

    // ✅ Handle predefined methods
    final method = PrayerMethod.fromName(_versiSalat);
    if (method != null) return method;

    switch (_versiSalat) {
      case 'Persatuan Islam':
        return PrayerMethod.persatuanIslam;
      case 'Kemenag RI':
        return PrayerMethod.kemenagRI;
      case 'Nahdlatul Ulama':
        return PrayerMethod.nahdlatulUlama;
      case 'Muhammadiyah':
        return PrayerMethod.muhammadiyah;
      case 'Egyptian General Authority of Survey':
        return PrayerMethod.egyptianGeneralAuthority;
      case 'Islamic Society of North America':
        return PrayerMethod.islamicSocietyNorthAmerica;
      case 'Muslim World League':
        return PrayerMethod.muslimWorldLeague;
      case 'University of Islamic Science, Karachi':
        return PrayerMethod.universityIslamicScienceKarachi;
      default:
        return PrayerMethod.persatuanIslam;
    }
  }

  // ── Persistence Helpers ───────────────────────────────────────────────────

  void _saveBool(String key, bool value) {
    _prefs?.setBool(key, value);
  }

  void _saveString(String key, String value) {
    _prefs?.setString(key, value);
  }

  void _saveInt(String key, int value) {
    _prefs?.setInt(key, value);
  }

  // ── Save All (for explicit save button) ───────────────────────────────────

  Future<void> saveAll() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();

    await prefs.setBool(
        _SettingsKeys.elevationCorrection, _useElevationCorrection);
    await prefs.setString(_SettingsKeys.versiSalat, _versiSalat);
    await prefs.setString(_SettingsKeys.kalender, _kalender);
    await prefs.setString(_SettingsKeys.kiblat, _kiblat);
    await prefs.setBool(_SettingsKeys.notifikasiEnabled, _notifikasiEnabled);
    await prefs.setString(
        _SettingsKeys.akurasiHitungan, _akurasiHitungan); // ✅ BARU
    await prefs.setString(_SettingsKeys.bahasa, _bahasa); // ✅ BARU
    await prefs.setDouble('customSubuhAngle', _customSubuhAngle);
    await prefs.setDouble('customIsyaAngle', _customIsyaAngle);

    for (final entry in _ihtiyath.entries) {
      await prefs.setInt(_SettingsKeys.ihtiyath(entry.key), entry.value);
    }
  }
}
