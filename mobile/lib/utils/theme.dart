import 'package:flutter/material.dart';

class AppTheme {
  // High Contrast Theme for Accessibility
  static ThemeData get highContrastTheme {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: Colors.black,
      scaffoldBackgroundColor: Colors.white,
      colorScheme: const ColorScheme.light(
        primary: Colors.black,
        secondary: Colors.yellow,
        surface: Colors.white,
        background: Colors.white,
        error: Colors.red,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: Colors.black,
        onBackground: Colors.black,
        onError: Colors.white,
      ),
      textTheme: _largeTextTheme(Colors.black),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 72),
          textStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey[200],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.black, width: 3),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.black, width: 3),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.yellow, width: 4),
        ),
        contentPadding: const EdgeInsets.all(20),
      ),
    );
  }

  // Standard Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFF2E7D32),
      scaffoldBackgroundColor: Colors.grey[50],
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF2E7D32),
        secondary: Color(0xFFFFA000),
        surface: Colors.white,
        background: Color(0xFFF5F5F5),
        error: Color(0xFFD32F2F),
      ),
      textTheme: _standardTextTheme(Colors.black87),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 56),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  // Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: const Color(0xFF388E3C),
      scaffoldBackgroundColor: const Color(0xFF121212),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF388E3C),
        secondary: Color(0xFFFFB300),
        surface: Color(0xFF1E1E1E),
        background: Color(0xFF121212),
        error: Color(0xFFCF6679),
      ),
      textTheme: _standardTextTheme(Colors.white),
    );
  }

  static TextTheme _largeTextTheme(Color color) {
    return TextTheme(
      displayLarge: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: color),
      displayMedium: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: color),
      displaySmall: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: color),
      headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w600, color: color),
      headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: color),
      headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: color),
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: color),
      titleMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: color),
      titleSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: color),
      bodyLarge: TextStyle(fontSize: 20, color: color),
      bodyMedium: TextStyle(fontSize: 18, color: color),
      bodySmall: TextStyle(fontSize: 16, color: color),
      labelLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: color),
    );
  }

  static TextTheme _standardTextTheme(Color color) {
    return TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: color),
      displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color),
      displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: color),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: color),
      bodyLarge: TextStyle(fontSize: 16, color: color),
      bodyMedium: TextStyle(fontSize: 14, color: color),
    );
  }
}
