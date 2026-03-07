import 'package:flutter/material.dart';

/// App color scheme matching Glyde Expo theme (dark green palette).
class AppColors {
  AppColors._();

  static const Color darkText = Color(0xFFdcdcdc);
  static const Color darkBackground = Color(0xFF0E0E0E);
  static const Color darkPrimary = Color(0xFF009102);
  static const Color darkSecondary = Color(0xFFdeffdc);
  static const Color darkAccent = Color(0xFF9dff3b);
  static const Color darkTint = Color(0xFF9dff3b);
  static const Color darkTabIconDefault = Color(0xFF6b7a6a);
  static const Color darkBorder = Color(0xFF2a3329);
  static const Color darkCard = Color(0xFF0E0E0E);

  static const Color lightText = Color(0xFF131313);
  static const Color lightBackground = Color(0xFFdeffdc);
  static const Color lightPrimary = Color(0xFF009102);
  static const Color lightSecondary = Color(0xFF131313);
  static const Color lightAccent = Color(0xFF009102);
  static const Color lightTint = Color(0xFF009102);
  static const Color lightTabIconDefault = Color(0xFF6b7a6a);
  static const Color lightBorder = Color(0xFFb8e0b6);
  static const Color lightCard = Color(0xFFc8ffc6);

  static ColorScheme dark(Brightness brightness) => ColorScheme.dark(
        primary: darkPrimary,
        secondary: darkSecondary,
        surface: darkBackground,
        onPrimary: darkSecondary,
        onSecondary: darkText,
        onSurface: darkText,
        error: Colors.red,
        onError: Colors.white,
      );

  static ColorScheme light(Brightness brightness) => ColorScheme.light(
        primary: lightPrimary,
        secondary: lightSecondary,
        surface: lightBackground,
        onPrimary: lightSecondary,
        onSecondary: lightText,
        onSurface: lightText,
        error: Colors.red,
        onError: Colors.white,
      );
}

/// Theme data for Glyde app.
class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: AppColors.dark(Brightness.dark),
      scaffoldBackgroundColor: AppColors.darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.darkText,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontSize: 22, height: 1.45, color: AppColors.darkText),
        bodyMedium: TextStyle(fontSize: 16, color: AppColors.darkText),
        bodySmall: TextStyle(fontSize: 14, color: AppColors.darkText),
        titleMedium: TextStyle(fontSize: 15, color: AppColors.darkText),
      ),
    );
  }

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: AppColors.light(Brightness.light),
      scaffoldBackgroundColor: AppColors.lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightBackground,
        foregroundColor: AppColors.lightText,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontSize: 22, height: 1.45, color: AppColors.lightText),
        bodyMedium: TextStyle(fontSize: 16, color: AppColors.lightText),
        bodySmall: TextStyle(fontSize: 14, color: AppColors.lightText),
        titleMedium: TextStyle(fontSize: 15, color: AppColors.lightText),
      ),
    );
  }
}
