import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Brand {
  /// Blue for actions, red to catch the eye, green for "good".
  static const main = Color(0xFF1565D8);
  static const mainDark = Color(0xFF0D47A1);
  static const red = Color(0xFFD32F2F);
  static const ink = Color(0xFF1A2230);
  static const grey = Color(0xFF5F6673);
  static const line = Color(0xFFE5E7EC);
  static const paper = Color(0xFFF5F6F8);
  static const tint = Color(0xFFE9F2FE);
  static const green = Color(0xFF12804A);

  /// Takes turns on rows of cards.
  static const three = [main, red, green];
  static const whatsapp = Color(0xFF128C4B);
}

ThemeData repairLinkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.main,
    primary: Brand.main,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: Brand.ink,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  const label = TextStyle(
      fontFamily: 'packages/repair_core/Poppins',
      fontSize: 16,
      fontWeight: FontWeight.w600);
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    fontFamily: 'packages/repair_core/Poppins',
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Brand.ink,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(
          fontFamily: 'packages/repair_core/Poppins',
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: Brand.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            minimumSize: const Size(64, 54), shape: shape, textStyle: label)),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(64, 54),
            shape: shape,
            textStyle: label,
            foregroundColor: Brand.ink,
            side: const BorderSide(color: Brand.line))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Brand.paper,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(Brand.line),
      enabledBorder: border(Brand.line),
      focusedBorder: border(Brand.main, 2),
    ),
    dividerTheme: const DividerThemeData(color: Brand.line, space: 1),
    snackBarTheme:
        const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
