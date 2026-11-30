import 'package:flutter_test/flutter_test.dart';
import 'package:galarmy/services/geocoding_service.dart';

void main() {
  test('PlaceSearchResult formats title and subtitle cleanly', () {
    const withSub = PlaceSearchResult(
      title: 'Ramses Station',
      subtitle: 'Cairo, Egypt',
      latitude: 30.0626,
      longitude: 31.2497,
    );
    expect(withSub.displayName, 'Ramses Station, Cairo, Egypt');

    const titleOnly = PlaceSearchResult(
      title: 'Cairo',
      subtitle: '',
      latitude: 30.0444,
      longitude: 31.2357,
    );
    expect(titleOnly.displayName, 'Cairo');
  });

  test('GeocodingService returns empty results for blank query', () async {
    final service = GeocodingService();
    final res = await service.searchPlaces('   ');
    expect(res.results, isEmpty);
    expect(res.hasNetworkError, isFalse);
  });
}
