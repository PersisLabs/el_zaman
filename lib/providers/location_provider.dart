// lib/providers/location_provider.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/constants.dart';
import '../utils/device_profile.dart';
import '../utils/kota_list.dart';

// ─── LocationProvider ────────────────────────────────────────────────────────

class LocationProvider extends ChangeNotifier {
  // ─── Constants ────────────────────────────────────────────────────────────
  static const String _elevationWorkerUrl =
      'https://elevation-proxy.abusabda24.workers.dev';
  static const String _timezoneApiUrl =
      'http://api.timezonedb.com/v2.1/get-time-zone';
  static String get _timezoneApiKey => dotenv.env['TIMEZONE_API_KEY'] ?? '';

  static const double _geoDistanceThreshold = 100.0;
  static const double _elevDistanceThreshold = 50.0;
  static const double _tzDistanceThreshold =
      50000.0; // 50km untuk update timezone
  static const Duration _geoDebounceDuration = Duration(seconds: 5);
  static const Duration _elevationDebounceDuration = Duration(seconds: 10);
  static const Duration _timezoneDebounceDuration = Duration(seconds: 30);
  static const Duration _httpTimeout = Duration(seconds: 10);

  // ─── State: GPS ───────────────────────────────────────────────────────────
  double _gpsLatitude = AppConstants.defaultLatitude;
  double _gpsLongitude = AppConstants.defaultLongitude;
  double _gpsElevation = AppConstants.defaultElevation;
  String _gpsLocationName = 'Menunggu GPS...';

  // ─── State: Manual ────────────────────────────────────────────────────────
  double _manualLatitude = AppConstants.defaultLatitude;
  double _manualLongitude = AppConstants.defaultLongitude;
  double _manualElevation = AppConstants.defaultElevation;
  String _manualLocationName = 'Ubung, Denpasar-Bali';
  double? _manualTimezoneOffset;
  String? _manualTimezoneName;

  // ─── State: Timezone from API ─────────────────────────────────────────────
  double? _apiTimezoneOffset;
  String? _apiTimezoneName;
  bool _timezoneLoading = false;
  DateTime? _lastTimezoneFetch;
  double? _lastTzLat;
  double? _lastTzLon;

  // ─── State: Mode ──────────────────────────────────────────────────────────
  bool _useAutoLocation = true;
  bool _useListLokasi = false;
  String? _selectedKotaNama;
  bool _isManualLocation = false; // ✅ Track apakah lokasi dari user input

  // ─── State: Status ────────────────────────────────────────────────────────
  bool _isLoading = false;
  bool _hasLocation = false;
  bool _ready = false;
  String? _errorMessage;
  StreamSubscription<Position>? _positionStream;

  // ─── State: Elevation Loading ─────────────────────────────────────────────
  bool _elevationLoading = false;
  String? _elevationError;

  // ─── State: Debounce & Tracking ───────────────────────────────────────────
  DateTime? _lastGeoTime;
  DateTime? _lastElevationTime;
  double? _lastGeoLat;
  double? _lastGeoLon;
  double? _lastElevLat;
  double? _lastElevLon;

  // ─── Public Getters ───────────────────────────────────────────────────────

  bool get useAutoLocation => _useAutoLocation;
  bool get useListLokasi => _useListLokasi;
  String? get selectedKotaNama => _selectedKotaNama;
  bool get isManualLocation =>
      _isManualLocation; // ✅ Getter untuk track manual location

  // ✅ Getters utama: return data sesuai mode aktif
  double get latitude => _useAutoLocation ? _gpsLatitude : _manualLatitude;
  double get longitude => _useAutoLocation ? _gpsLongitude : _manualLongitude;
  double get elevation => _useAutoLocation ? _gpsElevation : _manualElevation;
  String get locationName =>
      _useAutoLocation ? _gpsLocationName : _manualLocationName;

  // ✅ GETTER TIMEZONE - LOGIKA BARU
  double get timezoneOffset {
    // 1. Prioritas: Mode list kota dengan timezone manual
    if (_useListLokasi && _manualTimezoneOffset != null) {
      return _manualTimezoneOffset!;
    }

    // 2. Prioritas: Hasil dari API timezone (mode GPS)
    if (_useAutoLocation && _apiTimezoneOffset != null) {
      return _apiTimezoneOffset!;
    }

    // 3. Fallback: Manual timezone offset (jika user sudah input manual)
    if (!_useAutoLocation && _manualTimezoneOffset != null) {
      return _manualTimezoneOffset!;
    }

    // 4. ✅ Fallback terakhir = Device timezone
    return DateTime.now().timeZoneOffset.inMinutes / 60.0;
  }

  // Getter untuk timezone name (opsional, untuk debug/fitur lain)
  String? get timezoneName {
    if (_useListLokasi && _manualTimezoneName != null) {
      return _manualTimezoneName;
    }
    return _apiTimezoneName;
  }

  bool get elevationLoading => _elevationLoading;
  String? get elevationError => _elevationError;
  bool get ready => _ready;
  bool get isLoading => _isLoading;
  bool get hasLocation => _hasLocation;
  String? get errorMessage => _errorMessage;
  bool get timezoneLoading => _timezoneLoading;

  // ─── Constructor & Init ───────────────────────────────────────────────────

  LocationProvider() {
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _manualTimezoneOffset = prefs.getDouble('manualTimezoneOffset');
    _manualTimezoneName = prefs.getString('manualTimezoneName');
    _isManualLocation =
        prefs.getBool('isManualLocation') ?? false; // ✅ Load from cache
    await _loadFromCache();
    if (DeviceProfile.isTv) {
      // Android TV tidak punya GPS: pakai lokasi manual / daftar kota yang
      // tersimpan, tanpa menyalakan stream GPS (yang hanya akan gagal).
      _isLoading = false;
      _hasLocation = true;
      _ready = true;
      _errorMessage = null;
      notifyListeners();
      return;
    }
    // Sudah ada lokasi tersimpan (cache GPS terakhir, lokasi manual, atau
    // kota pilihan) → langsung siap dipakai. GPS tetap dinyalakan untuk
    // memperbarui posisi, tapi jadwal tidak perlu menunggu sinyal GPS
    // (yang bisa lama/tak kunjung datang di dalam gedung masjid).
    if (!_useAutoLocation ||
        _isManualLocation ||
        _useListLokasi ||
        prefs.containsKey('gpsLatitude')) {
      _hasLocation = true;
      _ready = true;
      notifyListeners();
    }
    await _startLocationStream();
  }

  // ─── Cache Management ─────────────────────────────────────────────────────

  Future<void> _loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();

    _useAutoLocation = prefs.getBool('useAutoLocation') ?? true;
    _useListLokasi = prefs.getBool('useListLokasi') ?? false;
    if (DeviceProfile.isTv) {
      // TV: GPS tidak tersedia. Bawaan sumber lokasi = daftar kota (paling
      // mudah dipilih dengan remote), kecuali user sudah mengisi manual.
      _useAutoLocation = false;
      _useListLokasi = prefs.getBool('useListLokasi') ?? true;
    }
    _selectedKotaNama = prefs.getString('selectedKotaNama');
    _isManualLocation =
        prefs.getBool('isManualLocation') ?? false; // ✅ Load from cache

    // Cache GPS
    _gpsLatitude =
        prefs.getDouble('gpsLatitude') ?? AppConstants.defaultLatitude;
    _gpsLongitude =
        prefs.getDouble('gpsLongitude') ?? AppConstants.defaultLongitude;
    _gpsElevation =
        prefs.getDouble('gpsElevation') ?? AppConstants.defaultElevation;
    _gpsLocationName = prefs.getString('gpsLocationName') ?? 'Menunggu GPS...';

    // Cache Manual
    _manualLatitude =
        prefs.getDouble('manualLatitude') ?? AppConstants.defaultLatitude;
    _manualLongitude =
        prefs.getDouble('manualLongitude') ?? AppConstants.defaultLongitude;
    _manualElevation =
        prefs.getDouble('manualElevation') ?? AppConstants.defaultElevation;
    _manualLocationName =
        prefs.getString('manualLocationName') ?? 'Ubung, Denpasar-Bali';
    _manualTimezoneOffset = prefs.getDouble('manualTimezoneOffset');
    _manualTimezoneName = prefs.getString('manualTimezoneName');

    // Cache Timezone API
    _apiTimezoneOffset = prefs.getDouble('apiTimezoneOffset');
    _apiTimezoneName = prefs.getString('apiTimezoneName');
    _lastTzLat = prefs.getDouble('lastTzLat');
    _lastTzLon = prefs.getDouble('lastTzLon');
  }

  Future<void> _saveGpsToCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('gpsLatitude', _gpsLatitude);
    await prefs.setDouble('gpsLongitude', _gpsLongitude);
    await prefs.setDouble('gpsElevation', _gpsElevation);
    await prefs.setString('gpsLocationName', _gpsLocationName);
  }

  Future<void> _saveTimezoneToCache() async {
    final prefs = await SharedPreferences.getInstance();
    if (_apiTimezoneOffset != null) {
      await prefs.setDouble('apiTimezoneOffset', _apiTimezoneOffset!);
    }
    if (_apiTimezoneName != null) {
      await prefs.setString('apiTimezoneName', _apiTimezoneName!);
    }
    if (_lastTzLat != null) {
      await prefs.setDouble('lastTzLat', _lastTzLat!);
    }
    if (_lastTzLon != null) {
      await prefs.setDouble('lastTzLon', _lastTzLon!);
    }
  }

  // ─── Public API: Mode Toggle ──────────────────────────────────────────────

  Future<void> setAutoLocation(bool value) async {
    if (value && DeviceProfile.isTv) return; // TV tidak punya GPS
    _useAutoLocation = value;
    if (value) _useListLokasi = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('useAutoLocation', value);
    await prefs.setBool('useListLokasi', _useListLokasi);

    if (value) {
      _resetTrackingCache();
      _errorMessage = null;
      await refreshLocation();
    } else {
      if (_isManualDataDefault()) {
        _copyGpsToManual();
        await _saveManualToCache();
      }
    }
    notifyListeners();
  }

  Future<void> setUseListLokasi(bool value) async {
    _useListLokasi = value;
    if (value) _useAutoLocation = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('useListLokasi', value);
    await prefs.setBool('useAutoLocation', _useAutoLocation);
    notifyListeners();
  }

  Future<void> setKotaDariList(KotaData kota) async {
    _manualLatitude = kota.latitude;
    _manualLongitude = kota.longitude;
    _manualElevation = kota.elevation;
    _manualLocationName = kota.displayName;
    _manualTimezoneOffset = kota.timezoneOffset;
    _selectedKotaNama = kota.nama;

    // Reset API timezone saat ganti kota manual
    _apiTimezoneOffset = null;
    _apiTimezoneName = null;

    await _saveManualToCache();
    notifyListeners();
  }

  // ─── Public API: Manual Setters (per field) ───────────────────────────────

  Future<void> setManualLatitude(double value) async {
    _manualLatitude = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('manualLatitude', value);
    notifyListeners();
  }

  // ✅ PERUBAHAN PENTING: setManualLongitude TIDAK auto-calculate timezone
  Future<void> setManualLongitude(double value) async {
    _manualLongitude = value;

    // Reset API timezone (karena ini manual input)
    _apiTimezoneOffset = null;
    _apiTimezoneName = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('manualLongitude', value);
    // Jangan save timezone di sini

    notifyListeners();
  }

  Future<void> setManualElevation(double value) async {
    _manualElevation = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('manualElevation', value);
    notifyListeners();
  }

  Future<void> setManualLocationName(String value) async {
    _manualLocationName = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('manualLocationName', value);
    notifyListeners();
  }

  Future<void> setManualTimezoneOffset(double value) async {
    _manualTimezoneOffset = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('manualTimezoneOffset', value);
    notifyListeners();
  }

  Future<void> setManualTimezoneName(String value) async {
    _manualTimezoneName = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('manualTimezoneName', value);
    notifyListeners();
  }

  // ─── Public API: Interactive Map Location (NEW) ───────────────────────────
  /// 📍 Dipanggil saat user tap peta atau drag marker
  Future<void> setManualLocation(double latitude, double longitude) async {
    _manualLatitude = latitude;
    _manualLongitude = longitude;
    _isManualLocation = true;
    _useAutoLocation = false;

    // 🔄 Reset cache tracking agar API dipanggil ulang
    _lastElevLat = null;
    _lastElevLon = null;
    _lastElevationTime = null;
    _lastTzLat = null;
    _lastTzLon = null;
    _lastTimezoneFetch = null;
    _apiTimezoneOffset = null; // Reset agar fetch ulang

    // 1. Update nama lokasi
    await _updateManualLocationName(latitude, longitude);

    // 2. ✅ AWAIT Timezone API DULU (ini yang penting!)
    await _fetchTimezoneFromApi(latitude, longitude);

    // 3. Simpan hasil timezone ke manual
    if (_apiTimezoneOffset != null) {
      _manualTimezoneOffset = _apiTimezoneOffset;
      debugPrint('✅ Timezone from API: UTC$_manualTimezoneOffset');
    } else {
      // Fallback: hitung dari longitude jika API gagal
      _manualTimezoneOffset = (longitude / 15).round().toDouble();
      debugPrint(
          '⚠️ Timezone API gagal, fallback ke longitude: UTC$_manualTimezoneOffset');
    }

    // 4. Fetch elevasi
    await _fetchElevation(latitude, longitude);
    _manualElevation = _gpsElevation;

    // 5. Save to cache
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('useAutoLocation', false);
    await prefs.setBool('isManualLocation', true);
    await prefs.setDouble('manualLatitude', latitude);
    await prefs.setDouble('manualLongitude', longitude);
    await prefs.setDouble('manualElevation', _manualElevation);
    await prefs.setDouble('manualTimezoneOffset', _manualTimezoneOffset!);

    notifyListeners();
  }

  /// 🔍 Dipanggil saat user pilih dari search box
  Future<void> setLocationFromSearch({
    required double latitude,
    required double longitude,
    required String locationName,
  }) async {
    _manualLatitude = latitude;
    _manualLongitude = longitude;
    _manualLocationName = locationName;
    _isManualLocation = true;
    _useAutoLocation = false;

    // 🔄 Reset cache tracking
    _lastElevLat = null;
    _lastElevLon = null;
    _lastElevationTime = null;
    _lastTzLat = null;
    _lastTzLon = null;
    _lastTimezoneFetch = null;
    _apiTimezoneOffset = null; // Reset agar fetch ulang

    // 1. ✅ AWAIT Timezone API DULU
    await _fetchTimezoneFromApi(latitude, longitude);

    // 2. Simpan hasil timezone
    if (_apiTimezoneOffset != null) {
      _manualTimezoneOffset = _apiTimezoneOffset;
      debugPrint('✅ Timezone from API: UTC$_manualTimezoneOffset');
    } else {
      // Fallback
      _manualTimezoneOffset = (longitude / 15).round().toDouble();
      debugPrint('⚠️ Timezone API gagal, fallback: UTC$_manualTimezoneOffset');
    }

    // 3. Fetch elevasi
    await _fetchElevation(latitude, longitude);
    _manualElevation = _gpsElevation;

    // 4. Save to cache
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('useAutoLocation', false);
    await prefs.setBool('isManualLocation', true);
    await prefs.setString('manualLocationName', locationName);
    await prefs.setDouble('manualLatitude', latitude);
    await prefs.setDouble('manualLongitude', longitude);
    await prefs.setDouble('manualElevation', _manualElevation);
    await prefs.setDouble('manualTimezoneOffset', _manualTimezoneOffset!);

    notifyListeners();
  }

  // Helper untuk reverse geocoding manual location
  Future<void> _updateManualLocationName(double lat, double lon) async {
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(lat, lon);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final parts = [place.locality, place.administrativeArea]
            .where((e) => e != null && e.isNotEmpty)
            .toList();

        _manualLocationName = parts.isNotEmpty
            ? parts.join(', ')
            : '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';
      }
    } catch (e) {
      debugPrint('❌ Reverse geocoding error: $e');
      _manualLocationName =
          '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';
    }
  }

  // ─── Public API: Refresh ──────────────────────────────────────────────────

  Future<void> refreshLocation() async {
    if (DeviceProfile.isTv) return; // TV tidak punya GPS
    _isLoading = true;
    notifyListeners();

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _gpsLatitude = pos.latitude;
      _gpsLongitude = pos.longitude;
      _hasLocation = true;
      _ready = true;

      // Reset cache agar semua data diperbarui
      _resetTrackingCache();
      _apiTimezoneOffset = null; // Force fetch timezone baru
      _apiTimezoneName = null;
      _errorMessage = null;

      await Future.wait([
        _updateLocationName(pos.latitude, pos.longitude),
        _fetchElevation(pos.latitude, pos.longitude),
        _fetchTimezoneFromApi(pos.latitude, pos.longitude), // ✅ Fetch timezone
      ]);

      await _saveGpsToCache();
    } catch (e) {
      _errorMessage = 'Gagal refresh: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─── GPS Stream ───────────────────────────────────────────────────────────

  Future<void> _startLocationStream() async {
    await _positionStream?.cancel();
    _positionStream = null;

    _isLoading = true;
    notifyListeners();

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _errorMessage = "GPS tidak aktif";
        _isLoading = false;
        _ready = true;
        notifyListeners();
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _errorMessage = "Izin lokasi ditolak";
        _isLoading = false;
        _ready = true;
        notifyListeners();
        return;
      }

      const settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      );

      _positionStream = Geolocator.getPositionStream(
        locationSettings: settings,
      ).listen(
        _onLocationUpdate,
        onError: (e) {
          _errorMessage = "GPS error: $e";
          notifyListeners();
        },
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _onLocationUpdate(Position pos) async {
    _gpsLatitude = pos.latitude;
    _gpsLongitude = pos.longitude;
    _hasLocation = true;
    _ready = true;
    notifyListeners();

    // Cek apakah perlu update timezone (jika pindah > 50km)
    final needTzUpdate = _lastTzLat == null ||
        _lastTzLon == null ||
        Geolocator.distanceBetween(
                _lastTzLat!, _lastTzLon!, pos.latitude, pos.longitude) >=
            _tzDistanceThreshold;

    if (needTzUpdate) {
      _apiTimezoneOffset = null; // Reset agar fetch ulang
      _apiTimezoneName = null;
    }

    await Future.wait([
      if (_shouldUpdateGeocode(pos.latitude, pos.longitude))
        _updateLocationName(pos.latitude, pos.longitude),
      if (_shouldUpdateElevation(pos.latitude, pos.longitude))
        _fetchElevation(pos.latitude, pos.longitude),
      if (needTzUpdate) _fetchTimezoneFromApi(pos.latitude, pos.longitude),
    ]);

    await _saveGpsToCache();
  }

  // ─── Geocoding ────────────────────────────────────────────────────────────

  bool _shouldUpdateGeocode(double lat, double lon) {
    if (_lastGeoLat == null || _lastGeoLon == null) return true;
    return Geolocator.distanceBetween(_lastGeoLat!, _lastGeoLon!, lat, lon) >=
        _geoDistanceThreshold;
  }

  Future<void> _updateLocationName(double lat, double lon) async {
    try {
      if (_lastGeoTime != null &&
          DateTime.now().difference(_lastGeoTime!).inSeconds <
              _geoDebounceDuration.inSeconds) {
        return;
      }

      _lastGeoTime = DateTime.now();
      final placemarks = await Geocoding().placemarkFromCoordinates(lat, lon);

      if (placemarks.isEmpty) {
        _gpsLocationName =
            "${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}";
        notifyListeners();
        return;
      }

      final p = placemarks.first;
      final parts = [p.subLocality, p.locality]
          .where((e) => e != null && e.isNotEmpty)
          .toList();

      _gpsLocationName = parts.isNotEmpty
          ? parts.join(", ")
          : "${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}";

      _lastGeoLat = lat;
      _lastGeoLon = lon;
      notifyListeners();
    } catch (e) {
      _gpsLocationName = "${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}";
      notifyListeners();
    }
  }

  // ─── Elevation (Cloudflare Worker) ────────────────────────────────────────

  bool _shouldUpdateElevation(double lat, double lon) {
    if (_lastElevLat == null || _lastElevLon == null) return true;
    return Geolocator.distanceBetween(_lastElevLat!, _lastElevLon!, lat, lon) >=
        _elevDistanceThreshold;
  }

  Future<void> _fetchElevation(double lat, double lon) async {
    if (_lastElevationTime != null &&
        DateTime.now().difference(_lastElevationTime!).inSeconds <
            _elevationDebounceDuration.inSeconds) {
      return;
    }

    _elevationLoading = true;
    _elevationError = null;
    notifyListeners();

    try {
      _lastElevationTime = DateTime.now();

      final uri = Uri.parse('$_elevationWorkerUrl?lat=$lat&lon=$lon');
      final response = await http.get(uri).timeout(_httpTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final elev = data['elevation'];
        if (elev != null) {
          _gpsElevation = (elev as num).toDouble();
          _lastElevLat = lat;
          _lastElevLon = lon;
          debugPrint('✅ Elevasi: $_gpsElevation m (lat=$lat, lon=$lon)');
        }
      } else {
        _elevationError = 'HTTP ${response.statusCode}';
        _lastElevationTime = null;
        debugPrint('❌ Elevation Worker: ${response.statusCode}');
      }
    } on TimeoutException {
      _elevationError = 'Timeout';
      _lastElevationTime = null;
      debugPrint('⏱ Elevation Worker: timeout');
    } catch (e) {
      _elevationError = e.toString();
      _lastElevationTime = null;
      debugPrint('❌ Elevation Worker error: $e');
    } finally {
      _elevationLoading = false;
      notifyListeners();
    }
  }

  // ─── ⭐ TIMEZONE API (TimezoneDB) ─────────────────────────────────────────

  bool _shouldUpdateTimezone(double lat, double lon) {
    if (_timezoneLoading) return false;
    if (_lastTzLat == null || _lastTzLon == null) return true;

    final distance =
        Geolocator.distanceBetween(_lastTzLat!, _lastTzLon!, lat, lon);
    return distance >= _tzDistanceThreshold;
  }

  Future<void> _fetchTimezoneFromApi(double lat, double lon) async {
    if (!_shouldUpdateTimezone(lat, lon)) return;

    if (_lastTimezoneFetch != null &&
        DateTime.now().difference(_lastTimezoneFetch!).inSeconds <
            _timezoneDebounceDuration.inSeconds) {
      return;
    }

    _timezoneLoading = true;
    notifyListeners();

    try {
      _lastTimezoneFetch = DateTime.now();

      final uri = Uri.parse('$_timezoneApiUrl'
          '?key=$_timezoneApiKey'
          '&format=json'
          '&by=position'
          '&lat=$lat'
          '&lng=$lon');

      final response = await http.get(uri).timeout(_httpTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'OK') {
          _apiTimezoneName = data['zoneName'];
          _apiTimezoneOffset = (data['gmtOffset'] as num) / 3600.0;

          _lastTzLat = lat;
          _lastTzLon = lon;

          debugPrint('✅ Timezone: $_apiTimezoneName (UTC$_apiTimezoneOffset)');

          await _saveTimezoneToCache();
        } else {
          debugPrint('❌ TimezoneDB error: ${data['message']}');
        }
      } else {
        debugPrint('❌ TimezoneDB HTTP error: ${response.statusCode}');
      }
    } on TimeoutException {
      debugPrint('⏱ TimezoneDB timeout');
    } catch (e) {
      debugPrint('❌ TimezoneDB error: $e');
    } finally {
      _timezoneLoading = false;
      notifyListeners();
    }
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  bool _isManualDataDefault() {
    return _manualLatitude == AppConstants.defaultLatitude &&
        _manualLongitude == AppConstants.defaultLongitude;
  }

  void _copyGpsToManual() {
    _manualLatitude = _gpsLatitude;
    _manualLongitude = _gpsLongitude;
    _manualElevation = _gpsElevation;
    _manualLocationName = _gpsLocationName != 'Menunggu GPS...'
        ? _gpsLocationName
        : 'Lokasi Manual';
    if (_apiTimezoneOffset != null) {
      _manualTimezoneOffset = _apiTimezoneOffset;
    }
    if (_apiTimezoneName != null) {
      _manualTimezoneName = _apiTimezoneName;
    }
  }

  Future<void> _saveManualToCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('manualLatitude', _manualLatitude);
    await prefs.setDouble('manualLongitude', _manualLongitude);
    await prefs.setDouble('manualElevation', _manualElevation);
    await prefs.setString('manualLocationName', _manualLocationName);
    await prefs.setBool('isManualLocation', _isManualLocation); // ✅ Save flag

    if (_manualTimezoneOffset != null) {
      await prefs.setDouble('manualTimezoneOffset', _manualTimezoneOffset!);
    }
    if (_manualTimezoneName != null) {
      await prefs.setString('manualTimezoneName', _manualTimezoneName!);
    }
    if (_selectedKotaNama != null) {
      await prefs.setString('selectedKotaNama', _selectedKotaNama!);
    }
  }

  void _resetTrackingCache() {
    _lastElevLat = null;
    _lastElevLon = null;
    _lastElevationTime = null;
    _lastGeoLat = null;
    _lastGeoLon = null;
    _lastGeoTime = null;
  }

  // ─── Cleanup ──────────────────────────────────────────────────────────────

  void stop() {
    _positionStream?.cancel();
    _positionStream = null;
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  // ─── Helpers: Qibla Map ──────────────────────────────────────────────

  static const double kaabaLatitude = 21.0 + 25.0 / 60.0 + 21.02 / 3600.0;
  static const double kaabaLongitude = 39.0 + 49.0 / 60.0 + 34.27 / 3600.0;

  bool get isNearKaaba {
    final distance = Geolocator.distanceBetween(
        latitude, longitude, kaabaLatitude, kaabaLongitude);
    return distance < 1000; // 1km dari Ka'bah
  }

  /// Hitung bearing (sudut) dari lokasi user ke Ka'bah
  double calculateQiblaBearing() {
    return Geolocator.bearingBetween(
        latitude, longitude, kaabaLatitude, kaabaLongitude);
  }
}
