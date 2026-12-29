import 'package:flutter/material.dart';

abstract final class Palette {
  static const ink = Color(0xFF1D2B53);
  static const inkSoft = Color(0xFF52608A);
  static const page = Color(0xFFE9F1FB);
  static const card = Colors.white;
  static const line = Color(0xFFC9D8EE);
  static const marigold = Color(0xFFFFB52E);
  static const sky = Color(0xFF2B63B8);
  static const leaf = Color(0xFF1F7A54);
  static const coral = Color(0xFFBF3F2B);
  static const leafTint = Color(0xFFDDF3E8);
  static const coralTint = Color(0xFFFCE4DF);
  static const marigoldTint = Color(0xFFFFF0CF);
}

ThemeData buildTheme() {
  const font = 'BalooThambi2';
  const button = TextStyle(
      fontFamily: font, fontSize: 19, fontWeight: FontWeight.w700, height: 1.2);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
  return ThemeData(
    fontFamily: font,
    scaffoldBackgroundColor: Palette.page,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Palette.sky,
      primary: Palette.sky,
      secondary: Palette.marigold,
      surface: Palette.page,
      onSurface: Palette.ink,
      error: Palette.coral,
    ),
    textTheme: const TextTheme(
      headlineMedium:
          TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.15),
      titleLarge:
          TextStyle(fontSize: 23, fontWeight: FontWeight.w700, height: 1.2),
      titleMedium:
          TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.25),
      bodyLarge:
          TextStyle(fontSize: 19, fontWeight: FontWeight.w500, height: 1.45),
      bodyMedium:
          TextStyle(fontSize: 18, fontWeight: FontWeight.w500, height: 1.4),
    ).apply(bodyColor: Palette.ink, displayColor: Palette.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.page,
      foregroundColor: Palette.ink,
      scrolledUnderElevation: 0,
      toolbarHeight: 64,
      iconTheme: IconThemeData(size: 30, color: Palette.ink),
      titleTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 23,
          fontWeight: FontWeight.w700,
          color: Palette.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
          minimumSize: const Size(64, 58), textStyle: button, shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 58),
        textStyle: button,
        shape: shape,
        foregroundColor: Palette.ink,
        backgroundColor: Palette.card,
        side: const BorderSide(color: Palette.line, width: 2),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
          minimumSize: const Size(56, 56),
          textStyle: button,
          foregroundColor: Palette.sky),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.card,
      contentPadding: const EdgeInsets.all(18),
      hintStyle: const TextStyle(color: Palette.inkSoft),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Palette.line, width: 2),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.ink,
      contentTextStyle:
          TextStyle(fontFamily: font, fontSize: 18, color: Colors.white),
    ),
  );
}
