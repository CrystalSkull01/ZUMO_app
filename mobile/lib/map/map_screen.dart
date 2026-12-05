import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'location_sheet.dart';
import 'location_type.dart';
import 'map_api.dart';
import 'map_location.dart';

/// Approximate centre of Dehiwala Zoo.
const zooCenter = LatLng(6.8567, 79.8742);
const _initialZoom = 17.0;

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.api, this.showTiles = true});

  final MapApi? api;

  /// Tests turn this off so no network tiles are requested.
  final bool showTiles;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final MapApi _api = widget.api ?? MapApi();
  final _mapController = MapController();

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

  void _recenter() => _mapController.move(zooCenter, _initialZoom);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zoo Map')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: zooCenter,
              initialZoom: _initialZoom,
              minZoom: 15,
              maxZoom: 19,
            ),
            children: [
              if (widget.showTiles) ...[
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'lk.zumo.mobile',
                ),
                SimpleAttributionLayer(
                  alignment: Alignment.bottomLeft,
                  builder: (_) => const Text('© OpenStreetMap contributors'),
                ),
              ],
              MarkerLayer(
                markers: [
                  for (final location in _visible)
                    Marker(
                      point: location.position,
                      width: 40,
                      height: 40,
                      child: GestureDetector(
                        onTap: () => showLocationSheet(context, location),
                        child: _LocationPin(location: location),
                      ),
                    ),
                ],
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
    return Semantics(
      label: location.name,
      button: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: type.color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(blurRadius: 4, color: Colors.black26, offset: Offset(0, 2)),
          ],
        ),
        child: Icon(type.icon, color: Colors.white, size: 20),
      ),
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
