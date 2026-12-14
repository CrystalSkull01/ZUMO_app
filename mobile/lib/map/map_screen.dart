import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme.dart';
import 'animal_art.dart';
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
    this.animate = true,
  });

  final MapApi? api;

  /// Where the visitor's position comes from; the phone's GPS when null.
  final LocationSource? locationSource;

  /// Zoo outline and paths; loaded from the bundled asset when null.
  final ZooMapData? zooMap;

  /// Tests turn this off so no network tiles are requested.
  final bool showTiles;

  /// Animals on the map bob gently. Tests turn this off: an animation that
  /// never ends would stop pumpAndSettle from settling.
  final bool animate;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  /// One clock for every animal's bob; each pin offsets it by its own phase.
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  static const _minZoom = 16.0;
  static const _maxZoom = 19.0;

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

  /// Text typed in the search box, lower case.
  String _query = '';
  final _search = TextEditingController();

  List<MapLocation> get _visible => [
    for (final l in _locations)
      if ((_filter == null || l.type == _filter) &&
          (_query.isEmpty || l.name.toLowerCase().contains(_query)))
        l,
  ];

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
    if (widget.animate) _bob.repeat();
  }

  @override
  void dispose() {
    _bob.dispose();
    _positionSub?.cancel();
    _search.dispose();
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
        icon: const _DialogBadge(emoji: '🐯', color: ZooColors.gold),
        title: const Text(_tigerTitle, textAlign: TextAlign.center),
        content: const Text(
          "He's sniffed every bush and peeked behind every tree, but you're "
          'still outside the zoo. Come in through the gates. The monkeys '
          'are saving you a spot!',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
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
        icon: const _DialogBadge(emoji: '🐘', color: ZooColors.sageStrong),
        title: const Text(
          'Welcome to Dehiwala Zoo!',
          textAlign: TextAlign.center,
        ),
        content: const Text(
          "You're inside the zoo. Tap a pin to see what's there, or use the "
          'chips at the top to find food, toilets and more.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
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
                textColor: ZooColors.gold,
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

  CameraFit _fitZoo(ZooMapData zoo) =>
      _ZoomedFit(CameraFit.bounds(bounds: zoo.bounds), _extraZoom);

  void _showZoo() {
    final zoo = _zooMap;
    if (zoo != null) _mapController.fitCamera(_fitZoo(zoo));
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    _mapController.move(
      camera.center,
      (camera.zoom + delta).clamp(_minZoom, _maxZoom),
    );
  }

  /// Filters the pins and zooms in on what's left, so their names have room.
  void _onSearch(String text) {
    setState(() => _query = text.trim().toLowerCase());
    final found = _visible;
    if (_query.isEmpty || found.isEmpty || _zooMap == null) return;
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final l in found) l.position],
        padding: const EdgeInsets.fromLTRB(48, 72, 72, 96),
        maxZoom: _maxZoom,
      ),
    );
  }

  void _openPlace(MapLocation location) =>
      showLocationSheet(context, location, from: _me?.point);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final followingMe = _me != null && _access == LocationAccess.granted;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Zoo Map', style: textTheme.headlineMedium),
                  const SizedBox(height: 2),
                  Text(
                    _locations.isEmpty
                        ? 'Dehiwala National Zoological Gardens'
                        : '${_locations.length} places to explore',
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZooColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: _onSearch,
                decoration: InputDecoration(
                  hintText: 'Search animals, places…',
                  prefixIcon: const Icon(Icons.search, color: ZooColors.muted),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
            if (_locations.isNotEmpty)
              _FilterBar(
                types: {for (final l in _locations) l.type}.toList()
                  ..sort((a, b) => a.index.compareTo(b.index)),
                selected: _filter,
                onSelected: (type) => setState(() => _filter = type),
              )
            else
              const SizedBox(height: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                child: _MapCard(
                  child: Stack(
                    children: [
                      if (_zooMap case final zoo?) _map(zoo),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Column(
                          children: [
                            _MapButtonGroup(
                              children: [
                                _MapButton(
                                  icon: Icons.add,
                                  tooltip: 'Zoom in',
                                  onPressed: () => _zoomBy(1),
                                ),
                                _MapButton(
                                  icon: Icons.remove,
                                  tooltip: 'Zoom out',
                                  onPressed: () => _zoomBy(-1),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _MapButtonGroup(
                              children: [
                                _MapButton(
                                  icon: Icons.zoom_out_map,
                                  tooltip: 'Show the whole zoo',
                                  onPressed: _showZoo,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 16,
                        child: _LocateButton(
                          active: followingMe,
                          onPressed: _showMe,
                        ),
                      ),
                      if (_loading)
                        const Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          child: LinearProgressIndicator(
                            minHeight: 3,
                            backgroundColor: Colors.transparent,
                          ),
                        ),
                      if (_error != null)
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 84, // above the locate button
                          child: _ErrorBanner(message: _error!, onRetry: _load),
                        ),
                      if (!_loading &&
                          _error == null &&
                          _locations.isNotEmpty &&
                          _visible.isEmpty)
                        const Positioned(
                          left: 12,
                          right: 76,
                          bottom: 16,
                          child: _Hint(text: 'No places match your search.'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _map(ZooMapData zoo) {
    // Draw north to south so nearer animals stand in front of farther ones.
    final visible = _visible
      ..sort((a, b) => b.position.latitude.compareTo(a.position.latitude));
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        // initialCenter must sit inside the constraint, or flutter_map
        // asserts before the camera fit is applied.
        initialCenter: zoo.bounds.center,
        initialZoom: 17,
        initialCameraFit: _fitZoo(zoo),
        // Free to look around the neighbourhood, but not to get lost.
        cameraConstraint: CameraConstraint.containCenter(
          bounds: _padded(zoo.bounds, 0.004), // ~450 m
        ),
        minZoom: _minZoom,
        maxZoom: _maxZoom,
        backgroundColor: ZooColors.paper,
      ),
      children: [
        if (widget.showTiles)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'lk.zumo.mobile',
            tileBuilder: (context, tile, _) =>
                ColorFiltered(colorFilter: _softTiles, child: tile),
          ),
        PolygonLayer(
          polygons: [
            Polygon(
              points: zoo.boundary,
              color: ZooColors.sage.withValues(alpha: 0.55),
              borderColor: ZooColors.forest.withValues(alpha: 0.45),
              borderStrokeWidth: 2,
            ),
          ],
        ),
        PolylineLayer(
          polylines: [
            for (final path in zoo.paths)
              Polyline(
                points: path,
                strokeWidth: 5,
                color: const Color(0xFFF7EBCF),
                borderStrokeWidth: 1.5,
                borderColor: const Color(0xFFD9C597),
              ),
          ],
        ),
        MarkerLayer(
          markers: [
            for (final location in visible)
              Marker(
                point: location.position,
                width: 132,
                height: 84,
                child: _LocationPin(
                  location: location,
                  showName: visible.length <= 12,
                  bob: widget.animate ? _bob : null,
                  onTap: () => _openPlace(location),
                ),
              ),
          ],
        ),
        if (_me case final me?) ..._youAreHere(me),
        if (widget.showTiles)
          SimpleAttributionLayer(
            alignment: Alignment.bottomLeft,
            builder: (_) => const Text(
              '© OpenStreetMap',
              style: TextStyle(fontSize: 10, color: ZooColors.muted),
            ),
          ),
      ],
    );
  }
}

/// Fades the street map so the zoo and its pins stand out: less colour,
/// a little brighter and a little warmer.
const _softTiles = ColorFilter.matrix([
  0.62, 0.30, 0.05, 0, 18, //
  0.12, 0.80, 0.05, 0, 20, //
  0.12, 0.30, 0.52, 0, 10, //
  0, 0, 0, 1, 0, //
]);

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
          width: 140,
          height: 24,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Semantics(
                label: 'You are here',
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(blurRadius: 6, color: Colors.black26),
                    ],
                  ),
                ),
              ),
              const Positioned(
                left: 86,
                child: ExcludeSemantics(
                  child: _Label(text: 'You are here', color: blue),
                ),
              ),
            ],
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

/// The rounded frame the map sits in.
class _MapCard extends StatelessWidget {
  const _MapCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: ZooColors.sageStrong),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A07382E),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: ColoredBox(color: ZooColors.paper, child: child),
      ),
    );
  }
}

class _MapButtonGroup extends StatelessWidget {
  const _MapButtonGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: ZooColors.sage),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const SizedBox(
                width: 28,
                child: Divider(height: 1, color: ZooColors.sage),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      color: ZooColors.forestDeep,
      onPressed: onPressed,
    );
  }
}

/// The big round "show my location" button: green when we know where you are.
class _LocateButton extends StatelessWidget {
  const _LocateButton({required this.active, required this.onPressed});

  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Show my location',
      child: Material(
        color: active ? ZooColors.forest : Colors.white,
        shape: const CircleBorder(),
        elevation: 4,
        shadowColor: Colors.black38,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(
              active ? Icons.my_location : Icons.location_searching,
              color: active ? Colors.white : ZooColors.forest,
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationPin extends StatelessWidget {
  const _LocationPin({
    required this.location,
    required this.onTap,
    required this.showName,
    this.bob,
  });

  final MapLocation location;
  final VoidCallback onTap;

  /// Names only fit when a search or filter leaves a few pins.
  final bool showName;

  /// Makes animals bob; null keeps them still.
  final Animation<double>? bob;

  @override
  Widget build(BuildContext context) {
    final type = location.type;
    // Small dots when zoomed out so 60+ pins don't pile up, icons closer in.
    final zoom = MapCamera.of(context).zoom;
    final size = showName
        ? 34.0
        : (zoom < 17.9 ? 14.0 : (zoom < 18.6 ? 26.0 : 34.0));
    final showIcon = size > 14;
    final animal = showIcon ? animalFor(location) : null;

    final Widget bubble = animal != null
        // Lift the token so its base, not its middle, sits on the spot.
        ? Transform.translate(
            offset: Offset(0, -size * 0.36),
            child: AnimalToken(
              emoji: animal,
              size: size * 1.25,
              bob: bob,
              phase: (location.id * 0.37) % 1,
            ),
          )
        : _circle(type, size, showIcon);

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Semantics(label: location.name, button: true, child: bubble),
        ),
        if (showName)
          Positioned(
            top: 42 + size / 2 + 3,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: onTap,
                child: ExcludeSemantics(
                  child: _Label(text: location.name, color: ZooColors.ink),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _circle(LocationType type, double size, bool showIcon) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: showIcon ? Colors.white : type.color,
        shape: BoxShape.circle,
        border: Border.all(
          color: showIcon ? type.color : Colors.white,
          width: showIcon ? 2.5 : 2,
        ),
        boxShadow: const [
          BoxShadow(blurRadius: 6, color: Colors.black26, offset: Offset(0, 2)),
        ],
      ),
      child: showIcon
          ? Icon(type.icon, color: type.color, size: size * 0.55)
          : null,
    );
  }
}

/// Small white name tag under a pin.
class _Label extends StatelessWidget {
  const _Label({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 128),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black12)],
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Round coloured badge with an emoji, on top of a popup.
class _DialogBadge extends StatelessWidget {
  const _DialogBadge({required this.emoji, required this.color});

  final String emoji;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      height: 84,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.35),
        shape: BoxShape.circle,
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 44)),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Text(text, style: const TextStyle(color: ZooColors.muted)),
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
      color: Colors.white,
      elevation: 4,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: ZooColors.pink.withValues(alpha: 0.35),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off,
                size: 20,
                color: ZooColors.ink,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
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
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        children: [
          _chip(label: 'All', isSelected: selected == null, type: null),
          for (final type in types)
            _chip(
              label: type.label,
              icon: type.icon,
              iconColor: type.color,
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
    Color? iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        avatar: icon == null
            ? null
            : Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : iconColor,
              ),
        label: Text(label),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : ZooColors.ink,
          fontWeight: FontWeight.w600,
        ),
        selected: isSelected,
        showCheckmark: false,
        side: BorderSide(
          color: isSelected ? ZooColors.forest : ZooColors.sageStrong,
        ),
        onSelected: (_) => onSelected(isSelected ? null : type),
      ),
    );
  }
}
