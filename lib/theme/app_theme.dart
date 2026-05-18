import 'package:flutter/material.dart';

// Global reactive notifier for Theme Mode
final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(ThemeMode.light);

class AppTheme {
  // Premium Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: Colors.white,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF4F46E5), // Premium Indigo
        brightness: Brightness.light,
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFFF8FAFC),
        surfaceTintColor: Colors.transparent,
      ),
      fontFamily: 'Roboto',
    );
  }

  // Premium Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0B0F19), // Deep rich space black
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF6366F1), // Glowing Indigo
        brightness: Brightness.dark,
        surface: const Color(0xFF1E293B),
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFF1E293B), // Dark Slate
        surfaceTintColor: Colors.transparent,
      ),
      fontFamily: 'Roboto',
    );
  }
}
