import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Zoo outline and walkways, generated from a GPS walk by
/// `tools/osmand_to_zoo_map.py`.
class ZooMapData {
  ZooMapData({required this.boundary, required this.paths})
      : bounds = LatLngBounds.fromPoints(boundary);

  static const assetPath = 'assets/zoo_map.json';

  final List<LatLng> boundary;
  final List<List<LatLng>> paths;
  final LatLngBounds bounds;

  factory ZooMapData.fromJson(Map<String, dynamic> json) {
    List<LatLng> points(dynamic list) => [
          for (final p in list as List<dynamic>)
            LatLng(
              ((p as List<dynamic>)[0] as num).toDouble(),
              (p[1] as num).toDouble(),
            ),
        ];

    return ZooMapData(
      boundary: points(json['boundary']),
      paths: [for (final path in json['paths'] as List<dynamic>) points(path)],
    );
  }

  static Future<ZooMapData> load([AssetBundle? bundle]) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return ZooMapData.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}
