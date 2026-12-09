import 'package:flutter/material.dart';

class HerTrustTheme {
  // Primary palette colors
  static const Color deepObsidianPlum = Color(0xFF160E24);
  static const Color deepObsidianPlumAlt = Color(0xFF1A102B);
  static const Color brandRoyalPurple = Color(0xFF6A26CD);
  static const Color emeraldTeal = Color(0xFF0F9D8A);
  static const Color softLavenderCanvas = Color(0xFFF7F5FA);
  static const Color crispWhite = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFE5DFEE);

  // Semantic status colors
  static const Color statusTrusted = emeraldTeal;
  static const Color statusPending = Color(0xFFD97706);
  static const Color statusRisk = Color(0xFFDC2626);

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme.light(
          primary: brandRoyalPurple,
          secondary: emeraldTeal,
          surface: crispWhite,
        ),
        scaffoldBackgroundColor: softLavenderCanvas,
cardTheme: CardThemeData(      
      shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: cardBorder, width: 1),
          ),
          margin: const EdgeInsets.all(8),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: deepObsidianPlumAlt,
          foregroundColor: Colors.white,
          titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: brandRoyalPurple,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );
}
