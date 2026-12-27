import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class LocationSearchService {
  // ✅ 1. CACHE: Simpan hasil search agar tidak request berulang
  // Key: query lowercase, Value: hasil search
  final Map<String, List<Map<String, dynamic>>> _cache = {};

  // ✅ 2. DEBOUNCE: Timer untuk menunda request
  Timer? _debounceTimer;

  // API Key dari file .env
  static String get _apiKey => dotenv.env['GOOGLE_PLACES_API_KEY'] ?? '';

  /// 🔍 Method utama: Dipanggil dari UI dengan debounce
  Future<List<Map<String, dynamic>>> searchPlacesWithDebounce(
    String query, {
    Duration delay = const Duration(milliseconds: 300),
  }) async {
    // Batalkan timer sebelumnya jika user masih mengetik
    _debounceTimer?.cancel();

    // Buat Completer untuk mengembalikan Future
    final completer = Completer<List<Map<String, dynamic>>>();

    // Set timer baru
    _debounceTimer = Timer(delay, () async {
      try {
        final result = await searchPlaces(query);
        completer.complete(result);
      } catch (e) {
        completer.completeError(e);
      }
    });

    return completer.future;
  }

  /// 🔍 Method inti: Melakukan request ke Google Places API
  Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
    // ✅ 3. CEK CACHE DULU
    // Jika query sudah pernah dicari, ambil dari cache (hemat kuota!)
    final cacheKey = query.toLowerCase().trim();
    if (_cache.containsKey(cacheKey)) {
      debugPrint('📦 Cache hit untuk: "$query"');
      return _cache[cacheKey]!;
    }

    try {
      if (query.length < 3) return [];

      final url = Uri.parse(
          'https://maps.googleapis.com/maps/api/place/textsearch/json?'
          'query=${Uri.encodeComponent(query)}&'
          'key=$_apiKey');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] != 'OK' && data['status'] != 'ZERO_RESULTS') {
          debugPrint(
              '❌ API Error: ${data['status']} - ${data['error_message']}');
          return [];
        }

        final results = (data['results'] as List).map((place) {
          return {
            'name': place['name'] ?? place['formatted_address'],
            'address': place['formatted_address'],
            'lat': place['geometry']['location']['lat'],
            'lng': place['geometry']['location']['lng'],
          };
        }).toList();

        // ✅ 4. SIMPAN KE CACHE
        // Simpan hasil baru ke dalam map cache
        _cache[cacheKey] = results;
        debugPrint('💾 Cached ${results.length} results for "$query"');

        return results;
      }
    } catch (e) {
      debugPrint('❌ Search Exception: $e');
    }
    return [];
  }

  /// 🧹 Bersihkan cache (opsional, misal saat logout)
  void clearCache() {
    _cache.clear();
    _debounceTimer?.cancel();
  }
}
