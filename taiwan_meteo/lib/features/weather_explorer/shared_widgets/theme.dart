import 'package:flutter/material.dart';

/// Visual tokens from UIUX.md.
abstract final class AppColors {
  static const canvas = Color(0xFFF5F6F8);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE4E9ED);
  static const ink = Color(0xFF193348);
  static const muted = Color(0xFF607381);
  static const hero = Color(0xFF17394C);
  static const teal = Color(0xFF087C82);
  static const blue = Color(0xFF447EAB);
  static const amberSurface = Color(0xFFFFF1DB);
  static const amberText = Color(0xFF88551A);
  static const mint = Color(0xFFE3F2ED);
  static const orange = Color(0xFFF1B459);
  static const danger = Color(0xFFB3261E);
}

/// Spacing scale.
abstract final class Gap {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

/// Minimum touch target for controls.
const double minTouchTarget = 44;

const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];

ThemeData buildExplorerTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.hero,
    surface: AppColors.surface,
  ).copyWith(primary: AppColors.hero, secondary: AppColors.teal);
  const textTheme = TextTheme(
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    ),
    bodyMedium: TextStyle(fontSize: 14, color: AppColors.ink),
    bodySmall: TextStyle(fontSize: 12, color: AppColors.muted),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.canvas,
    textTheme: textTheme,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    cardTheme: const CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        side: BorderSide(color: AppColors.border),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(22)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(minTouchTarget, minTouchTarget),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(minTouchTarget, minTouchTarget),
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.border),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(minTouchTarget, minTouchTarget),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(minTouchTarget, minTouchTarget),
      ),
    ),
  );
}
