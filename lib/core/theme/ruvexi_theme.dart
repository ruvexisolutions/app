import 'package:flutter/material.dart';

class RuvexiTheme {
  // Brand Palette: Cream & Espresso (matching RUVEXI website)
  static const Color background = Color(0xFFF5ECE0); // Warm Cream
  static const Color surface = Color(0xFFE8D8C4);    // Warm Sand
  static const Color card = Color(0xFFE8D8C4);       // Warm Sand Card
  static const Color border = Color(0xFFD9C8B3);     // Sand Border

  static const Color primary = Color(0xFF36251D);       // Deep Espresso
  static const Color primaryAccent = Color(0xFF36251D); // Deep Espresso
  static const Color goldAccent = Color(0xFF9A8678);    // Soft Taupe
  static const Color textMuted = Color(0xFF756257);     // Muted Cocoa
  static const Color textSecondary = Color(0xFF9A8678); // Soft Taupe

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: background,
      primaryColor: primaryAccent,
      canvasColor: surface,
      cardColor: card,
      colorScheme: const ColorScheme.light(
        primary: primaryAccent,
        secondary: goldAccent,
        surface: surface,
        onPrimary: background,
        onSurface: primary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: primary,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: primary),
        titleTextStyle: TextStyle(
          color: primary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primaryAccent,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }

  // Backward-compatible alias so existing references continue to compile cleanly.
  static ThemeData get darkTheme => lightTheme;
}
