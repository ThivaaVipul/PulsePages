import 'package:flutter/material.dart';

/// The colors of the logo.
class AppColors {
  static const charcoal = Color(0xFF272727);
  static const cream = Color(0xFFEBDCC5);

  /// Cream mixed with charcoal, for longer text.
  static const softCream = Color(0xFFD6C9B4);

  /// For times, places and other details.
  static const muted = Color(0xFFBBAF9B);
  static const field = Color(0xFF3A3937);
}

/// The new look. Screens move to it one at a time.
final nightTheme = ThemeData(
  fontFamily: 'Manrope',
  colorScheme: const ColorScheme.dark(
    primary: AppColors.cream,
    onPrimary: AppColors.charcoal,
    surface: AppColors.charcoal,
    onSurface: AppColors.cream,
    onSurfaceVariant: AppColors.softCream,
  ),
);
