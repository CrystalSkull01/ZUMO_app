import 'package:flutter/material.dart';

import 'map/map_screen.dart';

void main() {
  runApp(const ZumoApp());
}

class ZumoApp extends StatelessWidget {
  const ZumoApp({super.key, this.home});

  /// Lets tests swap the start screen.
  final Widget? home;

  static const brandGreen = Color(0xFF004D3E);
  static const background = Color(0xFFFCFCF7);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zumo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: brandGreen,
          primary: brandGreen,
          surface: background,
        ),
        scaffoldBackgroundColor: background,
      ),
      home: home ?? const MapScreen(),
    );
  }
}
