import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../l10n/app_localizations.dart';
import '../services/geocoding_service.dart';
import '../theme/app_theme.dart';

enum _MapLayerStyle {
  streets,
  satellite,
  terrain,
}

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
  final FocusNode _searchFocus = FocusNode();
  final GeocodingService _geocoder = GeocodingService();

  Timer? _debounce;
  late LatLng _selectedPoint;
  LatLng? _myGpsPoint;
  late double _radiusMeters;
  late String _locationName;
  _MapLayerStyle _layerStyle = _MapLayerStyle.streets;
  List<PlaceSearchResult> _searchResults = [];
  bool _searching = false;
  bool _hasSearched = false;
  bool _searchNetworkError = false;
  bool _locating = false;

  static const List<double> _radiusPresets = [150, 300, 500, 1000, 2000];

  @override
  void initState() {
    super.initState();
    _selectedPoint = LatLng(widget.initialLatitude, widget.initialLongitude);
    _radiusMeters = widget.initialRadiusMeters.clamp(100, 5000);
    _locationName = widget.initialLocationName;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _autoCenterOnStartup();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _autoCenterOnStartup() async {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm != LocationPermission.always &&
          perm != LocationPermission.whileInUse) {
        return;
      }
      final pos = await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 5),
            ),
          );
      if (!mounted) return;
      final point = LatLng(pos.latitude, pos.longitude);
      setState(() => _myGpsPoint = point);
      if (_locationName.isEmpty) {
        await _selectCoordinates(point);
      }
    } catch (_) {}
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _searchResults = [];
        _hasSearched = false;
        _searchNetworkError = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 420), () {
      _search(value);
    });
  }

  Future<void> _search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _searchResults = [];
        _hasSearched = false;
        _searchNetworkError = false;
      });
      return;
    }

    setState(() {
      _searching = true;
      _searchNetworkError = false;
    });

    final result = await _geocoder.searchPlaces(
      trimmed,
      nearLatitude: _selectedPoint.latitude,
      nearLongitude: _selectedPoint.longitude,
    );
    if (!mounted) return;

    setState(() {
      _searching = false;
      _hasSearched = true;
      _searchResults = result.results;
      _searchNetworkError = result.hasNetworkError;
    });
  }

  double _zoomForRadius(double radiusMeters) {
    if (radiusMeters <= 200) return 16.0;
    if (radiusMeters <= 400) return 15.0;
    if (radiusMeters <= 800) return 14.0;
    if (radiusMeters <= 1500) return 13.0;
    if (radiusMeters <= 3000) return 12.0;
    return 11.0;
  }

  Future<void> _selectCoordinates(
    LatLng point, {
    String? knownName,
    double? zoom,
  }) async {
    _searchFocus.unfocus();
    setState(() {
      _selectedPoint = point;
      _searchResults = [];
      _hasSearched = false;
      _searchNetworkError = false;
      _locationName = knownName ?? '';
    });
    _mapController.move(point, zoom ?? _zoomForRadius(_radiusMeters));

    if (knownName == null) {
      final resolved =
          await _geocoder.reverseGeocode(point.latitude, point.longitude);
      if (mounted) {
        setState(() => _locationName = resolved);
      }
    }
  }

  Future<void> _useCurrentGps(AppLocalizations l10n) async {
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
        final point = LatLng(pos.latitude, pos.longitude);
        setState(() => _myGpsPoint = point);
        await _selectCoordinates(
          point,
          zoom: _zoomForRadius(_radiusMeters),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('perm_needed_title'))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('gps_fetch_error'))),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _zoomBy(double delta) {
    final nextZoom = (_mapController.camera.zoom + delta).clamp(3.0, 20.0);
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  void _setRadius(double meters) {
    setState(() => _radiusMeters = meters);
    _mapController.move(_selectedPoint, _zoomForRadius(meters));
  }

  String _tileUrl() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (_layerStyle) {
      case _MapLayerStyle.streets:
        return isDark
            ? 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png'
            : 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}';
      case _MapLayerStyle.satellite:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
      case _MapLayerStyle.terrain:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}';
    }
  }

  void _cycleOrPickLayer(AppLocalizations l10n) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('map_layers'),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _LayerOption(
                        icon: Icons.map_rounded,
                        label: l10n.t('map_default'),
                        selected: _layerStyle == _MapLayerStyle.streets,
                        onTap: () {
                          setState(() => _layerStyle = _MapLayerStyle.streets);
                          Navigator.pop(ctx);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _LayerOption(
                        icon: Icons.satellite_alt_rounded,
                        label: l10n.t('map_satellite'),
                        selected: _layerStyle == _MapLayerStyle.satellite,
                        onTap: () {
                          setState(
                              () => _layerStyle = _MapLayerStyle.satellite);
                          Navigator.pop(ctx);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _LayerOption(
                        icon: Icons.terrain_rounded,
                        label: l10n.t('map_terrain'),
                        selected: _layerStyle == _MapLayerStyle.terrain,
                        onTap: () {
                          setState(() => _layerStyle = _MapLayerStyle.terrain);
                          Navigator.pop(ctx);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final showDropdown = _searchResults.isNotEmpty ||
        (_hasSearched && !_searching && _searchController.text.trim().isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('choose_zone')),
        actions: [
          IconButton(
            onPressed: () => _cycleOrPickLayer(l10n),
            tooltip: l10n.t('map_layers'),
            icon: const Icon(Icons.layers_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedPoint,
              initialZoom: _zoomForRadius(_radiusMeters),
              minZoom: 3,
              maxZoom: 20,
              onTap: (_, latLng) => _selectCoordinates(
                latLng,
                zoom: _mapController.camera.zoom,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: _tileUrl(),
                fallbackUrl: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                maxZoom: 19,
                maxNativeZoom: 19,
                userAgentPackageName: 'com.galarmy.galarmy',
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
                  if (_myGpsPoint != null)
                    Marker(
                      point: _myGpsPoint!,
                      width: 24,
                      height: 24,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A73E8),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  Marker(
                    point: _selectedPoint,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_pin,
                      color: Color(0xFFEA4335),
                      size: 48,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Center crosshair so user can also pan + tap "Set Pin Here"
          IgnorePointer(
            child: Center(
              child: Container(
                margin: const EdgeInsets.only(bottom: 150),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.accent.withValues(alpha: 0.65),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: AppTheme.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Google-Maps-style floating pill search bar & autocomplete dropdown
          Positioned(
            top: 12,
            left: 14,
            right: 14,
            child: Column(
              children: [
                Material(
                  elevation: 5,
                  borderRadius: BorderRadius.circular(28),
                  color: AppTheme.surfaceOf(context),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    onSubmitted: _search,
                    decoration: InputDecoration(
                      hintText: l10n.t('search_hint'),
                      filled: true,
                      fillColor: AppTheme.surfaceOf(context),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: const BorderSide(
                            color: AppTheme.accent, width: 1.5),
                      ),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_searching)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          else if (_searchController.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 20),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchResults = [];
                                  _hasSearched = false;
                                  _searchNetworkError = false;
                                });
                              },
                            ),
                          IconButton(
                            icon: const Icon(Icons.arrow_forward_rounded),
                            onPressed: () => _search(_searchController.text),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (showDropdown)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 240),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceOf(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderOf(context)),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: _searchResults.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(
                                  _searchNetworkError
                                      ? Icons.wifi_off_rounded
                                      : Icons.search_off_rounded,
                                  size: 20,
                                  color: AppTheme.textSecondaryOf(context),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _searchNetworkError
                                        ? l10n.t('search_network_error')
                                        : l10n.t('no_places_found'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textSecondaryOf(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: _searchResults.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: AppTheme.borderOf(context),
                            ),
                            itemBuilder: (context, index) {
                              final item = _searchResults[index];
                              return ListTile(
                                dense: true,
                                leading: const Icon(Icons.place_rounded,
                                    color: Color(0xFFEA4335)),
                                title: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: item.subtitle.isNotEmpty
                                    ? Text(
                                        item.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color:
                                              AppTheme.textSecondaryOf(context),
                                        ),
                                      )
                                    : null,
                                onTap: () {
                                  _searchController.text = item.title;
                                  _selectCoordinates(
                                    LatLng(item.latitude, item.longitude),
                                    knownName: item.displayName,
                                    zoom: _zoomForRadius(_radiusMeters),
                                  );
                                },
                              );
                            },
                          ),
                  ),
              ],
            ),
          ),

          // Right-side Google Maps style controls: Zoom +/-, Center on Pin, My GPS
          Positioned(
            right: 14,
            bottom: 248,
            child: Column(
              children: [
                _MapControlButton(
                  icon: Icons.add_rounded,
                  onTap: () => _zoomBy(1.0),
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  icon: Icons.remove_rounded,
                  onTap: () => _zoomBy(-1.0),
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  icon: Icons.center_focus_strong_rounded,
                  tooltip: l10n.t('recenter_pin'),
                  onTap: () => _mapController.move(
                    _selectedPoint,
                    _zoomForRadius(_radiusMeters),
                  ),
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  icon: Icons.my_location_rounded,
                  iconColor: const Color(0xFF1A73E8),
                  loading: _locating,
                  tooltip: l10n.t('use_my_gps'),
                  onTap: () => _useCurrentGps(l10n),
                ),
              ],
            ),
          ),

          // Drop pin at current map center pill
          Positioned(
            left: 14,
            bottom: 248,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.surfaceOf(context),
                foregroundColor: AppTheme.textPrimaryOf(context),
                elevation: 4,
                side: BorderSide(color: AppTheme.borderOf(context)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              onPressed: () {
                final center = _mapController.camera.center;
                _selectCoordinates(
                  center,
                  zoom: _mapController.camera.zoom,
                );
              },
              icon: const Icon(Icons.push_pin_rounded,
                  size: 18, color: Color(0xFFEA4335)),
              label: Text(
                l10n.t('drop_pin_here'),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),

          // Bottom radius presets + slider + confirm card
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
              decoration: BoxDecoration(
                color: AppTheme.surfaceOf(context),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border:
                    Border(top: BorderSide(color: AppTheme.borderOf(context))),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 14,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded,
                          color: Color(0xFFEA4335), size: 20),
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
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.t('trigger_radius'),
                        style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondaryOf(context)),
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
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _radiusPresets.map((preset) {
                        final selected = (_radiusMeters - preset).abs() < 1;
                        final label = preset >= 1000
                            ? '${(preset / 1000).toStringAsFixed(0)} km'
                            : '${preset.round()} m';
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(label,
                                style: const TextStyle(fontSize: 12)),
                            selected: selected,
                            selectedColor: AppTheme.accentSoft,
                            visualDensity: VisualDensity.compact,
                            side: BorderSide(
                              color: selected
                                  ? AppTheme.accent
                                  : AppTheme.borderOf(context),
                            ),
                            onSelected: (_) => _setRadius(preset),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  Slider(
                    value: _radiusMeters,
                    min: 100,
                    max: 5000,
                    divisions: 49,
                    onChanged: (v) {
                      setState(() => _radiusMeters = (v / 50).round() * 50.0);
                    },
                    onChangeEnd: (v) {
                      _mapController.move(
                        _selectedPoint,
                        _zoomForRadius(_radiusMeters),
                      );
                    },
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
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
                            locationName: _locationName.isNotEmpty
                                ? _locationName
                                : '${_selectedPoint.latitude.toStringAsFixed(4)}, ${_selectedPoint.longitude.toStringAsFixed(4)}',
                          ),
                        );
                      },
                      child: Text(
                        l10n.t('confirm_zone'),
                        style: const TextStyle(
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

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? iconColor;
  final bool loading;

  const _MapControlButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.iconColor,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final btn = Material(
      elevation: 4,
      color: AppTheme.surfaceOf(context),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: loading ? null : onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.borderOf(context)),
          ),
          child: loading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  icon,
                  size: 22,
                  color: iconColor ?? AppTheme.textPrimaryOf(context),
                ),
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

class _LayerOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LayerOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accentSoft : AppTheme.elevatedOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppTheme.accent : AppTheme.borderOf(context),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon,
                color: selected
                    ? AppTheme.accent
                    : AppTheme.textSecondaryOf(context)),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? AppTheme.accent
                    : AppTheme.textPrimaryOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
