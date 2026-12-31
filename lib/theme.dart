import 'package:flutter/material.dart';

class AppColors {
  /// The outlines and the text.
  static const ink = Color(0xFF1A1426);
  static const paper = Colors.white;

  /// The craft table everything lies on.
  static const desk = Color(0xFF0E7466);

  /// The lines of the notebook.
  static const rule = Color(0xFFB5D3F0);

  /// For details on paper.
  static const muted = Color(0xFF5B5670);
  static const danger = Color(0xFFB3261E);

  static const yellow = Color(0xFFFFC92B);
  static const red = Color(0xFFFF4F3F);
  static const pink = Color(0xFFFF8FB4);
  static const blue = Color(0xFF6EC8FF);
  static const orange = Color(0xFFFFA24A);
  static const violet = Color(0xFFB79CFF);
}

/// The font of the stickers and titles.
const comicFont = 'Bangers';

/// The outline of everything that can be tapped.
const inkSide = BorderSide(color: AppColors.ink, width: 2.5);

final appTheme = ThemeData(
  fontFamily: 'Comic Neue',
  // The regular font is too thin for small text.
  textTheme: const TextTheme(
    bodyLarge: TextStyle(fontWeight: FontWeight.w700),
    bodyMedium: TextStyle(fontWeight: FontWeight.w700),
  ),
  colorScheme: const ColorScheme.light(
    primary: AppColors.yellow,
    onPrimary: AppColors.ink,
    secondary: AppColors.yellow,
    onSecondary: AppColors.ink,
    surface: AppColors.paper,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.ink,
    error: AppColors.danger,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      minimumSize: const Size(48, 44),
      shape: const RoundedRectangleBorder(),
      side: inkSide,
      disabledBackgroundColor: const Color(0xFFE4E1EA),
      disabledForegroundColor: AppColors.muted,
      textStyle: _buttonText,
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.ink,
      textStyle: _buttonText,
    ),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: AppColors.ink,
  ),
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: AppColors.ink,
    selectionColor: AppColors.yellow.withAlpha(130),
    selectionHandleColor: AppColors.red,
  ),
  inputDecorationTheme: const InputDecorationTheme(
    labelStyle: TextStyle(
      fontWeight: FontWeight.w700,
      color: AppColors.muted,
    ),
    floatingLabelStyle: TextStyle(
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: inkSide,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: AppColors.ink, width: 4),
    ),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: AppColors.paper,
    shape: RoundedRectangleBorder(side: inkSide),
    titleTextStyle: TextStyle(
      fontFamily: comicFont,
      fontSize: 30,
      height: 1.1,
      color: AppColors.ink,
    ),
    contentTextStyle: TextStyle(
      fontFamily: 'Comic Neue',
      fontSize: 17,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    ),
  ),
  popupMenuTheme: const PopupMenuThemeData(
    color: AppColors.paper,
    shape: RoundedRectangleBorder(side: inkSide),
  ),
  // Like the box of a comic where the narrator talks.
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.yellow,
    shape: RoundedRectangleBorder(side: inkSide),
    contentTextStyle: TextStyle(
      fontFamily: 'Comic Neue',
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    ),
  ),
);

const _buttonText = TextStyle(
  fontFamily: 'Comic Neue',
  fontSize: 16,
  fontWeight: FontWeight.w700,
);
