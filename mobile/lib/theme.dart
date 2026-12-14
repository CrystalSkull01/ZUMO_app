import 'package:flutter/material.dart';

/// Brand colours, the same as the landing page (landing-page/styles.css).
abstract final class ZooColors {
  static const ivory = Color(0xFFFCFCF7);
  static const paper = Color(0xFFF4F3E9);
  static const forest = Color(0xFF004D3E);
  static const forestDeep = Color(0xFF07382E);
  static const ink = Color(0xFF12372F);
  static const muted = Color(0xFF687C73);
  static const sage = Color(0xFFE6EEE2);
  static const sageStrong = Color(0xFFC9D9C5);
  static const gold = Color(0xFFDFB96F);
  static const pink = Color(0xFFE4A2A0);
}

ThemeData zumoTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: ZooColors.forest,
    primary: ZooColors.forest,
    onPrimary: Colors.white,
    secondary: ZooColors.gold,
    surface: ZooColors.ivory,
    onSurface: ZooColors.ink,
    outline: ZooColors.sageStrong,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final text = base.textTheme.apply(
    bodyColor: ZooColors.ink,
    displayColor: ZooColors.forestDeep,
  );

  return base.copyWith(
    scaffoldBackgroundColor: ZooColors.ivory,
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
      ),
      titleLarge: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      bodySmall: text.bodySmall?.copyWith(color: ZooColors.muted),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: ZooColors.forest,
      side: const BorderSide(color: ZooColors.sageStrong),
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        color: ZooColors.ink,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ZooColors.forest,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 48),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: ZooColors.ivory,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        color: ZooColors.forestDeep,
      ),
      contentTextStyle: text.bodyLarge?.copyWith(
        color: ZooColors.muted,
        height: 1.4,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: ZooColors.ivory,
      showDragHandle: true,
      dragHandleColor: ZooColors.sageStrong,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ZooColors.forestDeep,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: ZooColors.muted),
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: ZooColors.sageStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: ZooColors.sageStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: ZooColors.forest, width: 1.5),
      ),
    ),
  );
}
