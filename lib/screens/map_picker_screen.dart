import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../services/geocoding_service.dart';
import '../theme/app_theme.dart';

class PickedLocation {
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final String locationName;

  const PickedLocation({
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.locationName,
  });
}

class MapPickerScreen extends StatefulWidget {
  final double initialLatitude;
  final double initialLongitude;
  final double initialRadiusMeters;
  final String initialLocationName;

  const MapPickerScreen({
    super.key,
    required this.initialLatitude,
    required this.initialLongitude,
    required this.initialRadiusMeters,
    required this.initialLocationName,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final GeocodingService _geocoder = GeocodingService();

  late LatLng _selectedPoint;
  late double _radiusMeters;
  late String _locationName;
  List<PlaceSearchResult> _searchResults = [];
  bool _searching = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _selectedPoint = LatLng(widget.initialLatitude, widget.initialLongitude);
    _radiusMeters = widget.initialRadiusMeters.clamp(100, 5000);
    _locationName = widget.initialLocationName;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _searching = true);
    final results = await _geocoder.searchPlaces(query);
    if (!mounted) return;
    setState(() {
      _searching = false;
      _searchResults = results;
    });
  }

  Future<void> _selectCoordinates(LatLng point, {String? knownName}) async {
    setState(() {
      _selectedPoint = point;
      _searchResults = [];
      if (knownName != null) {
        _locationName = knownName;
      } else {
        _locationName = 'Resolving address...';
      }
    });
    _mapController.move(point, _mapController.camera.zoom);

    if (knownName == null) {
      final resolved =
          await _geocoder.reverseGeocode(point.latitude, point.longitude);
      if (mounted) {
        setState(() => _locationName = resolved);
      }
    }
  }

  Future<void> _useCurrentGps() async {
    setState(() => _locating = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
        await _selectCoordinates(LatLng(pos.latitude, pos.longitude));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not fetch current GPS location.')),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Alarm Zone'),
        actions: [
          IconButton(
            onPressed: _locating ? null : _useCurrentGps,
            tooltip: 'Use my GPS',
            icon: _locating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedPoint,
              initialZoom: 15,
              onTap: (_, latLng) => _selectCoordinates(latLng),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.galarmy.app',
              ),
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: _selectedPoint,
                    radius: _radiusMeters,
                    useRadiusInMeter: true,
                    color: AppTheme.accent.withValues(alpha: 0.22),
                    borderColor: AppTheme.accent,
                    borderStrokeWidth: 2.5,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedPoint,
                    width: 44,
                    height: 44,
                    child: const Icon(
                      Icons.location_pin,
                      color: AppTheme.accent,
                      size: 44,
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Search bar
          Positioned(
            top: 12,
            left: 14,
            right: 14,
            child: Column(
              children: [
                Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(14),
                  color: AppTheme.surface,
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    decoration: InputDecoration(
                      hintText: 'Search station, address, or landmark...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : IconButton(
                              icon: const Icon(Icons.arrow_forward_rounded),
                              onPressed: () => _search(_searchController.text),
                            ),
                    ),
                  ),
                ),
                if (_searchResults.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: AppTheme.border),
                      itemBuilder: (context, index) {
                        final item = _searchResults[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.place_outlined,
                              color: AppTheme.accent),
                          title: Text(
                            item.displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _selectCoordinates(
                            LatLng(item.latitude, item.longitude),
                            knownName: item.displayName.split(',').take(2).join(', '),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          // Bottom radius & confirm sheet
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: AppTheme.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded,
                          color: AppTheme.accent, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _locationName.isNotEmpty
                              ? _locationName
                              : '${_selectedPoint.latitude.toStringAsFixed(4)}, ${_selectedPoint.longitude.toStringAsFixed(4)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Trigger radius',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                      Text(
                        _radiusMeters >= 1000
                            ? '${(_radiusMeters / 1000).toStringAsFixed(1)} km'
                            : '${_radiusMeters.round()} m',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.accent,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _radiusMeters,
                    min: 100,
                    max: 5000,
                    divisions: 49,
                    onChanged: (v) {
                      setState(() => _radiusMeters = (v / 50).round() * 50.0);
                    },
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop(
                          PickedLocation(
                            latitude: _selectedPoint.latitude,
                            longitude: _selectedPoint.longitude,
                            radiusMeters: _radiusMeters,
                            locationName: _locationName,
                          ),
                        );
                      },
                      child: const Text(
                        'Confirm Alarm Zone',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
