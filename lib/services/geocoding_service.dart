import 'dart:convert';

import 'package:http/http.dart' as http;

class PlaceSearchResult {
  final String displayName;
  final double latitude;
  final double longitude;

  const PlaceSearchResult({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });
}

class GeocodingService {
  static const Map<String, String> _headers = {
    'User-Agent': 'GalarmyLocationAlarm/1.0 (mobile-app)',
    'Accept': 'application/json',
  };

  Future<List<PlaceSearchResult>> searchPlaces(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': trimmed,
      'format': 'json',
      'limit': '6',
      'addressdetails': '1',
    });

    try {
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return [];

      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((item) {
        final map = item as Map<String, dynamic>;
        return PlaceSearchResult(
          displayName: map['display_name'] as String? ?? 'Unknown place',
          latitude: double.parse(map['lat'] as String),
          longitude: double.parse(map['lon'] as String),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<String> reverseGeocode(double latitude, double longitude) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': latitude.toStringAsFixed(6),
      'lon': longitude.toStringAsFixed(6),
      'format': 'json',
    });

    try {
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final map = jsonDecode(response.body) as Map<String, dynamic>;
        final name = map['display_name'] as String?;
        if (name != null && name.isNotEmpty) {
          final parts = name.split(',').map((e) => e.trim()).toList();
          return parts.take(3).join(', ');
        }
      }
    } catch (_) {
      // Fallback to formatted coordinates when offline.
    }

    return '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
  }
}
