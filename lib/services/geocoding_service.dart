import 'dart:convert';

import 'package:http/http.dart' as http;

class PlaceSearchResult {
  final String title;
  final String subtitle;
  final double latitude;
  final double longitude;

  const PlaceSearchResult({
    required this.title,
    required this.subtitle,
    required this.latitude,
    required this.longitude,
  });

  String get displayName =>
      subtitle.isEmpty ? title : '$title, $subtitle';
}

class GeocodingResult {
  final List<PlaceSearchResult> results;
  final bool hasNetworkError;

  const GeocodingResult({
    required this.results,
    this.hasNetworkError = false,
  });
}

class GeocodingService {
  static const Map<String, String> _headers = {
    'User-Agent':
        'GalarmyApp/1.0 (https://github.com/abdelrahmanmansoureid-oss/galarmy)',
    'Accept': 'application/json',
  };

  Future<GeocodingResult> searchPlaces(
    String query, {
    double? nearLatitude,
    double? nearLongitude,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const GeocodingResult(results: []);
    }

    // Primary: Photon (fast OpenStreetMap autocomplete with location bias)
    final photonParams = <String, String>{
      'q': trimmed,
      'limit': '8',
    };
    if (nearLatitude != null && nearLongitude != null) {
      photonParams['lat'] = nearLatitude.toStringAsFixed(4);
      photonParams['lon'] = nearLongitude.toStringAsFixed(4);
    }

    var networkFailed = false;
    try {
      final uri = Uri.https('photon.komoot.io', '/api/', photonParams);
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 7));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final features = decoded['features'] as List<dynamic>? ?? const [];
        final parsed = features.map((f) {
          final feature = f as Map<String, dynamic>;
          final geom = feature['geometry'] as Map<String, dynamic>;
          final coords = geom['coordinates'] as List<dynamic>;
          final props = feature['properties'] as Map<String, dynamic>? ?? {};

          final name = (props['name'] as String?) ??
              (props['street'] as String?) ??
              (props['city'] as String?) ??
              trimmed;
          final parts = <String>[
            if (props['street'] != null && props['street'] != name)
              props['street'] as String,
            if (props['district'] != null) props['district'] as String,
            if (props['city'] != null && props['city'] != name)
              props['city'] as String,
            if (props['state'] != null) props['state'] as String,
            if (props['country'] != null) props['country'] as String,
          ];

          return PlaceSearchResult(
            title: name,
            subtitle: parts.take(3).join(', '),
            latitude: (coords[1] as num).toDouble(),
            longitude: (coords[0] as num).toDouble(),
          );
        }).toList();

        if (parsed.isNotEmpty) {
          return GeocodingResult(results: parsed);
        }
      }
    } catch (_) {
      networkFailed = true;
    }

    // Fallback: Nominatim
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'json',
        'limit': '6',
        'addressdetails': '1',
      });
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List<dynamic>;
        final parsed = data.map((item) {
          final map = item as Map<String, dynamic>;
          final full = map['display_name'] as String? ?? trimmed;
          final segments =
              full.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          return PlaceSearchResult(
            title: segments.isNotEmpty ? segments.first : full,
            subtitle: segments.skip(1).take(3).join(', '),
            latitude: double.parse(map['lat'] as String),
            longitude: double.parse(map['lon'] as String),
          );
        }).toList();
        return GeocodingResult(results: parsed);
      }
    } catch (_) {
      networkFailed = true;
    }

    return GeocodingResult(results: const [], hasNetworkError: networkFailed);
  }

  Future<String> reverseGeocode(double latitude, double longitude) async {
    // Try Photon reverse first, then Nominatim
    try {
      final uri = Uri.https('photon.komoot.io', '/reverse', {
        'lat': latitude.toStringAsFixed(6),
        'lon': longitude.toStringAsFixed(6),
      });
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final features = decoded['features'] as List<dynamic>? ?? const [];
        if (features.isNotEmpty) {
          final props =
              (features.first as Map<String, dynamic>)['properties']
                  as Map<String, dynamic>? ??
                  {};
          final parts = <String>[
            if (props['name'] != null) props['name'] as String,
            if (props['street'] != null && props['street'] != props['name'])
              props['street'] as String,
            if (props['city'] != null) props['city'] as String,
            if (props['country'] != null) props['country'] as String,
          ];
          if (parts.isNotEmpty) {
            return parts.take(3).join(', ');
          }
        }
      }
    } catch (_) {}

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': latitude.toStringAsFixed(6),
        'lon': longitude.toStringAsFixed(6),
        'format': 'json',
      });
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
    } catch (_) {}

    return '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
  }
}
