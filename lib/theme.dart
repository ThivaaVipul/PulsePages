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

  /// For things that delete.
  static const danger = Color(0xFFFFB4A8);
}

/// Messages at the bottom of the screen look the same everywhere.
const messageTheme = SnackBarThemeData(
  behavior: SnackBarBehavior.floating,
  backgroundColor: AppColors.cream,
  contentTextStyle: TextStyle(
    fontFamily: 'Manrope',
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.charcoal,
  ),
);

const _buttonText = TextStyle(
  fontFamily: 'Manrope',
  fontSize: 14,
  fontWeight: FontWeight.w700,
);
const _buttonPadding = EdgeInsets.symmetric(horizontal: 16);

/// The new look. Screens move to it one at a time.
final nightTheme = ThemeData(
  fontFamily: 'Manrope',
  colorScheme: const ColorScheme.dark(
    primary: AppColors.cream,
    onPrimary: AppColors.charcoal,
    secondary: AppColors.cream,
    onSecondary: AppColors.charcoal,
    surface: AppColors.charcoal,
    onSurface: AppColors.cream,
    onSurfaceVariant: AppColors.softCream,
    error: AppColors.danger,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      padding: _buttonPadding,
      textStyle: _buttonText,
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      padding: _buttonPadding,
      textStyle: _buttonText,
    ),
  ),
  dialogTheme: const DialogThemeData(backgroundColor: AppColors.field),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: AppColors.field,
  ),
  popupMenuTheme: const PopupMenuThemeData(color: AppColors.field),
  snackBarTheme: messageTheme,
);
