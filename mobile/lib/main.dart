import 'package:flutter/material.dart';

import 'map/map_screen.dart';
import 'theme.dart';

void main() {
  runApp(const ZumoApp());
}

class ZumoApp extends StatelessWidget {
  const ZumoApp({super.key, this.home});

  /// Lets tests swap the start screen.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zumo',
      debugShowCheckedModeBanner: false,
      theme: zumoTheme(),
      home: home ?? const MapScreen(),
    );
  }
}
