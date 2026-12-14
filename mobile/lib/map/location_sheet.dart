import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../theme.dart';
import 'animal_art.dart';
import 'map_location.dart';

/// Shows [location]'s details. With [from] (the visitor's position) it also
/// says how far away the place is.
Future<void> showLocationSheet(
  BuildContext context,
  MapLocation location, {
  LatLng? from,
}) {
  return showModalBottomSheet<void>(
    context: context,
    // Lets the sheet grow past half the screen to fit the turntable.
    isScrollControlled: true,
    builder: (_) => LocationSheet(location: location, from: from),
  );
}

class LocationSheet extends StatelessWidget {
  const LocationSheet({super.key, required this.location, this.from});

  final MapLocation location;
  final LatLng? from;

  /// "Approx. 120 m · 2 min walk", or null when the visitor is far away or
  /// their position is unknown.
  String? get _distance {
    final from = this.from;
    if (from == null) return null;
    final metres = const Distance().as(
      LengthUnit.Meter,
      from,
      location.position,
    );
    if (metres > 2000) return null; // not at the zoo
    final rounded = metres < 100
        ? (metres / 10).round() * 10
        : (metres / 50).round() * 50;
    final minutes = (metres / 80).ceil().clamp(1, 99); // ~80 m a minute
    return 'Approx. $rounded m · $minutes min walk';
  }

  @override
  Widget build(BuildContext context) {
    final type = location.type;
    final textTheme = Theme.of(context).textTheme;
    final distance = _distance;
    final animal = animalFor(location);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (animal != null) ...[
              AnimalStage(emoji: animal),
              const SizedBox(height: 16),
            ],
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: type.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(type.icon, color: type.color, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(location.name, style: textTheme.titleLarge),
                      const SizedBox(height: 6),
                      _Pill(text: type.label, color: type.color),
                    ],
                  ),
                ),
              ],
            ),
            if (distance != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.directions_walk,
                    size: 18,
                    color: ZooColors.forest,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    distance,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: ZooColors.forest,
                    ),
                  ),
                ],
              ),
            ],
            if (location.description case final description?
                when description.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                description,
                style: textTheme.bodyLarge?.copyWith(height: 1.45),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: location.verified
                    ? ZooColors.sage
                    : ZooColors.gold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    location.verified
                        ? Icons.verified_outlined
                        : Icons.info_outline,
                    size: 18,
                    color: ZooColors.forest,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    location.verified
                        ? 'Surveyed on a walk around the zoo'
                        : 'Position not yet verified',
                    style: textTheme.bodySmall?.copyWith(color: ZooColors.ink),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
