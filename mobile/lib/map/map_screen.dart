import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'location_sheet.dart';
import 'location_type.dart';
import 'map_api.dart';
import 'map_location.dart';
import 'user_location.dart';
import 'zoo_gate.dart';
import 'zoo_map_data.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    this.api,
    this.zooMap,
    this.locationSource,
    this.showTiles = true,
  });

  final MapApi? api;

  /// Where the visitor's position comes from; the phone's GPS when null.
  final LocationSource? locationSource;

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

  late final LocationSource _locationSource =
      widget.locationSource ?? const DeviceLocationSource();
  StreamSubscription<UserPosition>? _positionSub;
  LocationAccess? _access;
  UserPosition? _me;

  /// Set when the visitor asked to be shown before the first GPS fix came in.
  bool _showMeOnFix = false;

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
    _startLocation();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }

  /// Asks for location access and starts following the visitor.
  Future<LocationAccess> _startLocation() async {
    LocationAccess access;
    try {
      access = await _locationSource.requestAccess();
    } catch (_) {
      access = LocationAccess.serviceOff; // e.g. no GPS on this device
    }
    if (!mounted) return access;
    setState(() => _access = access);
    if (access == LocationAccess.granted && _positionSub == null) {
      _positionSub = _locationSource.positions().listen(
        (position) {
          if (!mounted) return;
          setState(() => _me = position);
          _checkGate(position);
          if (_showMeOnFix) {
            _showMeOnFix = false;
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            _goTo(position);
          }
        },
        onError: (_) {}, // keep the last known position
      );
    }
    return access;
  }

  /// Watches for the visitor walking in; made once the zoo outline has loaded.
  ZooGateWatcher? _gate;

  void _checkGate(UserPosition position) {
    final zoo = _zooMap;
    if (zoo == null) return;
    _gate ??= ZooGateWatcher(boundary: zoo.boundary);
    switch (_gate!.update(position)) {
      case GateEvent.entered:
        _welcome();
      case GateEvent.outside:
        // A pending locate-me tap shows it in _goTo; don't show it twice.
        if (!_showMeOnFix) _tigerCantFindYou();
      case null:
        break;
    }
  }

  static const _tigerTitle = "The tiger can't find you!";

  void _tigerCantFindYou() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Text('🐯', style: TextStyle(fontSize: 48)),
        title: const Text(_tigerTitle),
        content: const Text(
          "He's sniffed every bush and peeked behind every tree, but you're "
          'still outside the zoo. Come in through the gates. The monkeys '
          'are saving you a spot!',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('On my way!'),
          ),
        ],
      ),
    );
  }

  void _welcome() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.pets),
        title: const Text('Welcome to Dehiwala Zoo!'),
        content: const Text(
          "You're inside the zoo. Tap a pin to see what's there, or use the "
          'chips at the top to find food, toilets and more.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Start exploring'),
          ),
        ],
      ),
    );
  }

  bool _atZoo(UserPosition me) {
    final zoo = _zooMap;
    return zoo != null && _padded(zoo.bounds, 0.002).contains(me.point);
  }

  Future<void> _showMe() async {
    var access = _access;
    if (access != LocationAccess.granted) access = await _startLocation();
    if (!mounted) return;

    if (access != LocationAccess.granted) {
      _tell(
        access == LocationAccess.serviceOff
            ? 'Turn on location to see where you are.'
            : 'Allow location access to see where you are.',
        action: access == LocationAccess.denied
            ? null
            : SnackBarAction(
                label: 'Settings',
                onPressed: () => _locationSource.openSettings(access!),
              ),
      );
      return;
    }

    final me = _me;
    if (me == null) {
      _showMeOnFix = true;
      _tell('Finding your location…');
    } else {
      _goTo(me);
    }
  }

  void _goTo(UserPosition me) {
    final zoo = _zooMap;
    if (zoo != null && !insidePolygon(me.point, zoo.boundary)) {
      _tigerCantFindYou();
    }
    if (!_atZoo(me)) {
      _showZoo();
      return;
    }
    _mapController.move(me.point, math.max(_mapController.camera.zoom, 18));
  }

  void _tell(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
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

  /// The zoo is wide and phones are tall, so fitting the whole zoo leaves it
  /// small in the middle. Fit it, then zoom in a step; the sides pan into view.
  static const _extraZoom = 0.6;

  CameraFit _fitZoo(ZooMapData zoo) => _ZoomedFit(
    CameraFit.bounds(
      bounds: zoo.bounds,
      padding: const EdgeInsets.only(top: 56), // clear the filter chips
    ),
    _extraZoom,
  );

  void _showZoo() {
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
                // Free to look around the neighbourhood, but not to get lost.
                cameraConstraint: CameraConstraint.containCenter(
                  bounds: _padded(zoo.bounds, 0.004), // ~450 m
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
                if (_me case final me?) ..._youAreHere(me),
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
              // Top, under the filter chips: the bottom-right holds the
              // location buttons, which would cover the Retry button.
              left: 16,
              right: 16,
              top: 64,
              child: _ErrorBanner(message: _error!, onRetry: _load),
            ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'zoo',
            onPressed: _showZoo,
            tooltip: 'Show the whole zoo',
            child: const Icon(Icons.zoom_out_map),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'me',
            onPressed: _showMe,
            tooltip: 'Show my location',
            child: Icon(
              _me != null && _access == LocationAccess.granted
                  ? Icons.my_location
                  : Icons.location_searching,
            ),
          ),
        ],
      ),
    );
  }
}

/// Applies [inner], then zooms in by [extraZoom] around the same centre.
class _ZoomedFit extends CameraFit {
  const _ZoomedFit(this.inner, this.extraZoom);

  final CameraFit inner;
  final double extraZoom;

  @override
  MapCamera fit(MapCamera camera) {
    final fitted = inner.fit(camera);
    return fitted.withPosition(zoom: fitted.zoom + extraZoom);
  }
}

/// Blue dot with a soft circle showing how accurate the GPS fix is.
List<Widget> _youAreHere(UserPosition me) {
  const blue = Color(0xFF1A73E8);
  return [
    if (me.accuracyMeters > 3)
      CircleLayer(
        circles: [
          CircleMarker(
            point: me.point,
            radius: me.accuracyMeters,
            useRadiusInMeter: true,
            color: blue.withValues(alpha: 0.12),
            borderColor: blue.withValues(alpha: 0.35),
            borderStrokeWidth: 1,
          ),
        ],
      ),
    MarkerLayer(
      markers: [
        Marker(
          point: me.point,
          width: 24,
          height: 24,
          child: Semantics(
            label: 'You are here',
            child: Container(
              decoration: BoxDecoration(
                color: blue,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [
                  BoxShadow(blurRadius: 4, color: Colors.black26),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  ];
}

/// [b] grown by [degrees] on every side.
LatLngBounds _padded(LatLngBounds b, double degrees) => LatLngBounds(
  LatLng(b.south - degrees, b.west - degrees),
  LatLng(b.north + degrees, b.east + degrees),
);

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
