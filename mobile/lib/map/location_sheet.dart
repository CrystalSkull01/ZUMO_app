import 'package:flutter/material.dart';

import 'map_location.dart';

Future<void> showLocationSheet(BuildContext context, MapLocation location) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => LocationSheet(location: location),
  );
}

class LocationSheet extends StatelessWidget {
  const LocationSheet({super.key, required this.location});

  final MapLocation location;

  @override
  Widget build(BuildContext context) {
    final type = location.type;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: type.color,
                  foregroundColor: Colors.white,
                  child: Icon(type.icon),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(location.name, style: textTheme.titleLarge),
                      Text(type.label, style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            if (location.description case final description?
                when description.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(description, style: textTheme.bodyLarge),
            ],
            if (!location.verified) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: textTheme.bodySmall?.color,
                  ),
                  const SizedBox(width: 6),
                  Text('Position not yet verified', style: textTheme.bodySmall),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
