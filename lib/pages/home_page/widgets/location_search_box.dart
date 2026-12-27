// ═══════════════════════════════════════════════════════════════════
// WIDGET: LocationSearchBox - Search box untuk Google Places API
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:provider/provider.dart';

import '../../../providers/location_provider.dart';
import '../../../services/location_search_service.dart';
import '../../../theme/app_theme.dart';

import '/l10n/app_localizations.dart';

class LocationSearchBox extends StatelessWidget {
  final VoidCallback? onSearchComplete;

  const LocationSearchBox({
    super.key,
    this.onSearchComplete,
  });

  @override
  Widget build(BuildContext context) {
    //final l10n = AppLocalizations.of(context)!;
    final searchService = LocationSearchService();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TypeAheadField<Map<String, dynamic>>(
        builder: (context, controller, focusNode) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            style: const TextStyle(
              color: Colors.black,
              fontFamily: 'Poppins',
              fontSize: 12,
            ),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context)!.searchLocation, // ✅ L10n
              hintStyle: const TextStyle(
                color: Color(0xFF888888),
                fontFamily: 'Poppins',
                fontSize: 12,
              ),
              prefixIcon: const Icon(Icons.search,
                  color: AppTheme.lightGreen, size: 20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          );
        },

        // ✅ OPTIMASI: Gunakan method dengan Debounce & Cache
        suggestionsCallback: (pattern) async {
          if (pattern.length < 3) return [];
          return await searchService.searchPlacesWithDebounce(pattern);
        },

        itemBuilder: (context, suggestion) {
          return ListTile(
            leading: const Icon(Icons.location_on, color: Colors.redAccent),
            title: Text(suggestion['name']!),
            subtitle: Text(suggestion['address']!,
                maxLines: 1, overflow: TextOverflow.ellipsis),
          );
        },
        onSelected: (suggestion) async {
          final provider = context.read<LocationProvider>();

          await provider.setLocationFromSearch(
            latitude: suggestion['lat'],
            longitude: suggestion['lng'],
            locationName: suggestion['name'],
          );

          if (onSearchComplete != null) {
            onSearchComplete!();
          }

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '📍 Lokasi diubah ke: ${suggestion['name']}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: Colors.white,
                  ),
                ),
                backgroundColor: AppTheme.lightGreen,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        },
      ),
    );
  }
}
