import 'package:flutter/material.dart';

/// Warm, sunlit Playrix-inspired casual garden palette.
abstract final class GardenTheme {
  static const Color forestDark = Color(0xFF1E4627);
  static const Color emerald = Color(0xFF2E9E52);
  static const Color leafLight = Color(0xFF5BD96A);
  static const Color cream = Color(0xFFFFFBF0);
  static const Color parchment = Color(0xFFF6E8CE);
  static const Color woodDark = Color(0xFF4A2B13);
  static const Color woodWarm = Color(0xFF7A4820);
  static const Color gold = Color(0xFFFFC107);
  static const Color amber = Color(0xFFF59E0B);
  static const Color berry = Color(0xFFEF4444);
  static const Color blossom = Color(0xFFF472B6);
  static const Color sky = Color(0xFF38BDF8);

  static ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: forestDark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: emerald,
        primary: emerald,
        secondary: amber,
        surface: cream,
      ),
    );
  }
}
