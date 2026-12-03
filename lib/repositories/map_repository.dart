import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../models/zoo_map_data.dart';
import '../models/zoo_waypoint.dart';

typedef AssetTextLoader = Future<String> Function(String path);

/// Loads the zoo's waypoints and recorded routes from the bundled assets.
class MapRepository {
  static const waypointsAsset = 'assets/data/waypoints_flutter.json';
  static const routesAsset = 'assets/data/recorded_route.geojson';

  final AssetTextLoader _loadAsset;

  MapRepository({AssetTextLoader? assetLoader})
    : _loadAsset = assetLoader ?? ((path) => rootBundle.loadString(path));

  Future<ZooMapData> loadMapData() async {
    final files = await Future.wait([
      _loadAsset(waypointsAsset),
      _loadAsset(routesAsset),
    ]);

    final waypointJson = jsonDecode(files[0]) as List<dynamic>;
    final waypoints = waypointJson
        .map(
          (item) =>
              ZooWaypoint.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();

    final routeJson = jsonDecode(files[1]) as Map<String, dynamic>;
    final features = routeJson['features'] as List<dynamic>;
    final routes = <List<LatLng>>[];
    for (final feature in features) {
      final featureMap = Map<String, dynamic>.from(feature as Map);
      final geometry = Map<String, dynamic>.from(featureMap['geometry'] as Map);
      final coordinates = geometry['coordinates'] as List<dynamic>;
      if (geometry['type'] == 'LineString') {
        _addRoute(coordinates, routes);
      } else if (geometry['type'] == 'MultiLineString') {
        for (final line in coordinates.whereType<List<dynamic>>()) {
          _addRoute(line, routes);
        }
      }
    }

    return ZooMapData(waypoints: waypoints, routes: routes);
  }

  LatLng _parsePoint(List<dynamic> coordinates) {
    if (coordinates.length < 2 ||
        coordinates[0] is! num ||
        coordinates[1] is! num) {
      throw const FormatException(
        'GeoJSON point needs longitude and latitude.',
      );
    }
    return LatLng(
      (coordinates[1] as num).toDouble(),
      (coordinates[0] as num).toDouble(),
    );
  }

  void _addRoute(List<dynamic> coordinates, List<List<LatLng>> routes) {
    final points = coordinates
        .whereType<List<dynamic>>()
        .map(_parsePoint)
        .toList(growable: false);
    if (points.length >= 2) routes.add(points);
  }
}
