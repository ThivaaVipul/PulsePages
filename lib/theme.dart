import 'package:flutter/material.dart';

class AppColors {
  /// The stars, and what to tap next.
  static const star = Color(0xFFFFD45E);

  /// Text on white and yellow.
  static const ink = Color(0xFF16213E);

  /// For captions on the sky.
  static const soft = Color(0xFFE9EEF8);

  /// For times, places and other details on the sky.
  static const muted = Color(0xFFD6DEEF);

  /// Fields and buttons that let the sky through.
  static const glass = Color(0x1FFFFFFF);

  /// Menus and questions.
  static const panel = Color(0xFF24325F);

  /// For things that delete, on the sky and on paper.
  static const danger = Color(0xFFFFC4BA);
  static const dangerOnPaper = Color(0xFFB3261E);

  /// The page of the journal.
  static const paper = Colors.white;
  static const paperField = Color(0xFFEEF2FA);
  static const paperText = Color(0xFF34405F);
  static const paperMuted = Color(0xFF5B6685);
}

const _buttonText = TextStyle(
  fontFamily: 'Manrope',
  fontSize: 14,
  fontWeight: FontWeight.w700,
);
const _buttonPadding = EdgeInsets.symmetric(horizontal: 16);

/// For everything that's on the sky.
final skyTheme = _theme(
  const ColorScheme.dark(
    primary: AppColors.star,
    onPrimary: AppColors.ink,
    secondary: AppColors.star,
    onSecondary: AppColors.ink,
    surface: AppColors.panel,
    onSurface: Colors.white,
    onSurfaceVariant: AppColors.soft,
    error: AppColors.danger,
  ),
  text: Colors.white,
  field: AppColors.glass,
  label: Colors.white,
);

/// For the journal and for editing.
final paperTheme = _theme(
  const ColorScheme.light(
    primary: AppColors.star,
    onPrimary: AppColors.ink,
    secondary: AppColors.star,
    onSecondary: AppColors.ink,
    surface: AppColors.paper,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.paperText,
    error: AppColors.dangerOnPaper,
  ),
  text: AppColors.ink,
  field: AppColors.paperField,
  label: AppColors.paperMuted,
);

ThemeData _theme(
  ColorScheme colors, {
  required Color text,
  required Color field,
  required Color label,
}) => ThemeData(
  fontFamily: 'Manrope',
  colorScheme: colors,
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      padding: _buttonPadding,
      textStyle: _buttonText,
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: text,
      padding: _buttonPadding,
      textStyle: _buttonText,
    ),
  ),
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: text,
    selectionColor: AppColors.star.withAlpha(110),
    selectionHandleColor: AppColors.star,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: field,
    labelStyle: TextStyle(color: label),
    floatingLabelStyle: TextStyle(color: label),
    // Keeps the label inside the field.
    border: UnderlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: UnderlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: text, width: 2),
    ),
  ),
  popupMenuTheme: PopupMenuThemeData(color: colors.surface),
  // Messages look the same everywhere.
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: Colors.white,
    contentTextStyle: TextStyle(
      fontFamily: 'Manrope',
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
  ),
);
