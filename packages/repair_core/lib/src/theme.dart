import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Brand {
  static const orange = Color(0xFFF53700);
  static const orangeDark = Color(0xFFC92C00);
  static const cyan = Color(0xFF14E0E6);
  static const ink = Color(0xFF17181C);
  static const grey = Color(0xFF63666E);
  static const line = Color(0xFFE8E8EC);
  static const paper = Color(0xFFF7F7F9);
  static const tint = Color(0xFFFFEFEA);
  static const green = Color(0xFF12804A);
  static const whatsapp = Color(0xFF128C4B);
}

ThemeData repairLinkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.orange,
    primary: Brand.orange,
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
      backgroundColor: Brand.orange,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: TextStyle(
          fontFamily: 'packages/repair_core/Poppins',
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: Colors.white),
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
      focusedBorder: border(Brand.orange, 2),
    ),
    dividerTheme: const DividerThemeData(color: Brand.line, space: 1),
    snackBarTheme:
        const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
