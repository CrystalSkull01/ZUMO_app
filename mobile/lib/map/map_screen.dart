import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'location_sheet.dart';
import 'location_type.dart';
import 'map_api.dart';
import 'map_location.dart';
import 'zoo_map_data.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.api, this.zooMap, this.showTiles = true});

  final MapApi? api;

  /// Zoo outline and paths; loaded from the bundled asset when null.
  final ZooMapData? zooMap;

  /// Tests turn this off so no network tiles are requested.
  final bool showTiles;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final MapApi _api = widget.api ?? MapApi();
  final _mapController = MapController();

  ZooMapData? _zooMap;
  List<MapLocation> _locations = const [];
  bool _loading = true;
  String? _error;

  /// Selected filter; null shows every location.
  LocationType? _filter;

  List<MapLocation> get _visible => _filter == null
      ? _locations
      : _locations.where((l) => l.type == _filter).toList();

  @override
  void initState() {
    super.initState();
    _zooMap = widget.zooMap;
    if (_zooMap == null) {
      ZooMapData.load().then((map) {
        if (mounted) setState(() => _zooMap = map);
      });
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final locations = await _api.fetchLocations();
      if (!mounted) return;
      setState(() => _locations = locations);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not load zoo locations.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  CameraFit _fitZoo(ZooMapData zoo) => CameraFit.bounds(
    bounds: zoo.bounds,
    padding: const EdgeInsets.fromLTRB(16, 64, 16, 16),
  );

  void _recenter() {
    final zoo = _zooMap;
    if (zoo != null) _mapController.fitCamera(_fitZoo(zoo));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zoo Map')),
      body: Stack(
        children: [
          if (_zooMap case final zoo?)
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                // initialCenter must sit inside the constraint, or
                // flutter_map asserts before the camera fit is applied.
                initialCenter: zoo.bounds.center,
                initialZoom: 17,
                initialCameraFit: _fitZoo(zoo),
                cameraConstraint: CameraConstraint.containCenter(
                  bounds: zoo.bounds,
                ),
                minZoom: 16,
                maxZoom: 19,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              ),
              children: [
                if (widget.showTiles)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'lk.zumo.mobile',
                  ),
                _OutsideZooMask(zoo: zoo),
                PolylineLayer(
                  polylines: [
                    for (final path in zoo.paths)
                      Polyline(
                        points: path,
                        strokeWidth: 4,
                        color: const Color(0xFFF3E6C8),
                        borderStrokeWidth: 1.5,
                        borderColor: const Color(0xFFC9B58C),
                      ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    for (final location in _visible)
                      Marker(
                        point: location.position,
                        width: 32,
                        height: 32,
                        child: GestureDetector(
                          onTap: () => showLocationSheet(context, location),
                          child: _LocationPin(location: location),
                        ),
                      ),
                  ],
                ),
                if (widget.showTiles)
                  SimpleAttributionLayer(
                    alignment: Alignment.bottomLeft,
                    builder: (_) => const Text('© OpenStreetMap contributors'),
                  ),
              ],
            ),
          if (_locations.isNotEmpty)
            _FilterBar(
              types: {for (final l in _locations) l.type}.toList()
                ..sort((a, b) => a.index.compareTo(b.index)),
              selected: _filter,
              onSelected: (type) => setState(() => _filter = type),
            ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: _ErrorBanner(message: _error!, onRetry: _load),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.small(
        onPressed: _recenter,
        tooltip: 'Back to zoo',
        child: const Icon(Icons.my_location),
      ),
    );
  }
}

class _LocationPin extends StatelessWidget {
  const _LocationPin({required this.location});

  final MapLocation location;

  @override
  Widget build(BuildContext context) {
    final type = location.type;
    // Small dots when zoomed out so 60+ pins don't pile up; full icons up close.
    final zoom = MapCamera.of(context).zoom;
    final size = zoom < 17.5 ? 14.0 : (zoom < 18.5 ? 24.0 : 32.0);
    final showIcon = size > 14;

    return Semantics(
      label: location.name,
      button: true,
      child: Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: type.color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: showIcon ? 2 : 1.5),
            boxShadow: const [
              BoxShadow(
                blurRadius: 3,
                color: Colors.black26,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: showIcon
              ? Icon(type.icon, color: Colors.white, size: size * 0.55)
              : null,
        ),
      ),
    );
  }
}

/// Fades the map outside the zoo so the zoo stands out, while the
/// surrounding streets still show through and the map feels continuous.
class _OutsideZooMask extends StatelessWidget {
  const _OutsideZooMask({required this.zoo});

  final ZooMapData zoo;

  @override
  Widget build(BuildContext context) {
    const margin = 0.5; // degrees; far beyond any visible area
    final b = zoo.bounds;
    final outer = [
      LatLng(b.north + margin, b.west - margin),
      LatLng(b.north + margin, b.east + margin),
      LatLng(b.south - margin, b.east + margin),
      LatLng(b.south - margin, b.west - margin),
    ];

    return PolygonLayer(
      polygons: [
        Polygon(
          points: outer,
          holePointsList: [zoo.boundary],
          color: Theme.of(context).scaffoldBackgroundColor
              .withValues(alpha: 0.55),
          borderColor: Theme.of(context).colorScheme.primary,
          borderStrokeWidth: 2,
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            const Icon(Icons.cloud_off),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.types,
    required this.selected,
    required this.onSelected,
  });

  final List<LocationType> types;
  final LocationType? selected;
  final ValueChanged<LocationType?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          _chip(label: 'All', isSelected: selected == null, type: null),
          for (final type in types)
            _chip(
              label: type.label,
              icon: type.icon,
              isSelected: selected == type,
              type: type,
            ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool isSelected,
    required LocationType? type,
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        avatar: icon == null ? null : Icon(icon, size: 18),
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        onSelected: (_) => onSelected(isSelected ? null : type),
      ),
    );
  }
}
