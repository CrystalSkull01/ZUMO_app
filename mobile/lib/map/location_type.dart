import 'package:flutter/material.dart';

/// Mirrors the `type` CHECK constraint on the backend `map_locations` table.
enum LocationType {
  enclosure('Animals', Icons.pets, Color(0xFF2E7D32)),
  entrance('Entrance', Icons.login, Color(0xFF004D3E)),
  exit('Exit', Icons.logout, Color(0xFF5D4037)),
  food('Food', Icons.restaurant, Color(0xFFD9A45C)),
  toilet('Toilets', Icons.wc, Color(0xFF1565C0)),
  water('Water', Icons.water_drop, Color(0xFF0288D1)),
  restArea('Rest areas', Icons.chair, Color(0xFF6D8B74)),
  landmark('Landmarks', Icons.place, Color(0xFFBD827C)),
  other('Other', Icons.location_on, Colors.grey);

  const LocationType(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  /// Parses the backend value, e.g. `REST_AREA`. Unknown values map to [other].
  static LocationType fromApi(String? value) {
    switch (value?.toUpperCase()) {
      case 'ENCLOSURE':
        return enclosure;
      case 'ENTRANCE':
        return entrance;
      case 'EXIT':
        return exit;
      case 'FOOD':
        return food;
      case 'TOILET':
        return toilet;
      case 'WATER':
        return water;
      case 'REST_AREA':
        return restArea;
      case 'LANDMARK':
        return landmark;
      default:
        return other;
    }
  }
}
