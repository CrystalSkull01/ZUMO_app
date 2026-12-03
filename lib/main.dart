import 'package:flutter/material.dart';

import 'models/zoo_map_data.dart';
import 'repositories/map_repository.dart';

void main() {
  runApp(const ZooApp());
}

class ZooApp extends StatelessWidget {
  const ZooApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dehiwala Zoo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF004D3E)),
      ),
      home: const MapScreen(),
    );
  }
}

/// Starting point for the new map. It loads the zoo's waypoints and routes
/// (from the backend, falling back to bundled assets) and shows a summary.
/// Replace the body with the map widget.
class MapScreen extends StatefulWidget {
  final MapRepository? repository;

  const MapScreen({super.key, this.repository});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final Future<ZooMapData> _mapData =
      (widget.repository ?? MapRepository()).loadMapData();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zoo map')),
      body: FutureBuilder<ZooMapData>(
        future: _mapData,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load map data: ${snapshot.error}'),
            );
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(
            child: Text(
              '${data.waypoints.length} waypoints, '
              '${data.routes.length} routes loaded.\nMap goes here.',
              textAlign: TextAlign.center,
            ),
          );
        },
      ),
    );
  }
}
