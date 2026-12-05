import 'package:latlong2/latlong.dart';

import 'location_type.dart';

class MapLocation {
  const MapLocation({
    required this.id,
    required this.name,
    required this.type,
    required this.position,
    this.description,
    this.imageUrl,
    this.verified = false,
  });

  final int id;
  final String name;
  final LocationType type;
  final LatLng position;
  final String? description;
  final String? imageUrl;
  final bool verified;

  factory MapLocation.fromJson(Map<String, dynamic> json) {
    return MapLocation(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      type: LocationType.fromApi(json['type'] as String?),
      position: LatLng(
        (json['latitude'] as num).toDouble(),
        (json['longitude'] as num).toDouble(),
      ),
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      verified: json['verified'] as bool? ?? false,
    );
  }
}
