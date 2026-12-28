import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  AppTheme._();
  static const navy = Color(0xFF18255B);
  static const ocean = Color(0xFF105B72);
  static const gradient = LinearGradient(
      colors: [navy, ocean],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight);
  static const header = DecoratedBox(
      decoration: BoxDecoration(gradient: gradient), child: SizedBox.expand());

  static ThemeData get lightTheme => _theme(false);
  static ThemeData get darkTheme => _theme(true);

  static ThemeData _theme(bool dark) {
    final surface = dark ? const Color(0xFF1B293F) : Colors.white;
    final background = dark ? const Color(0xFF0E182B) : const Color(0xFFF2F6FA);
    final scheme = ColorScheme.fromSeed(
      seedColor: ocean,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: dark ? const Color(0xFF96D9FF) : const Color(0xFF23458A),
      onPrimary: dark ? navy : Colors.white,
      secondary: dark ? const Color(0xFF87F3DB) : const Color(0xFF006B61),
      surface: surface,
      onSurface: dark ? const Color(0xFFF2F6FF) : const Color(0xFF15233C),
      onSurfaceVariant:
          dark ? const Color(0xFFB8C8DD) : const Color(0xFF52647A),
    );
    final edge = scheme.onSurface.withValues(alpha: dark ? 0.12 : 0.09);
    final radius = BorderRadius.circular(18);
    final shape = RoundedRectangleBorder(borderRadius: radius);
    final field = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant));
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      primaryColor: scheme.primary,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      appBarTheme: const AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle.light,
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
              fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white)),
      cardTheme: CardThemeData(
          color: surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: shape.copyWith(side: BorderSide(color: edge))),
      dividerTheme: DividerThemeData(color: edge, thickness: 1),
      listTileTheme: ListTileThemeData(
          shape: shape,
          iconColor: scheme.primary,
          titleTextStyle: TextStyle(
              color: scheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w600),
          subtitleTextStyle:
              TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4)),
      inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: background,
          border: field,
          enabledBorder: field,
          focusedBorder: field.copyWith(
              borderSide: BorderSide(color: scheme.primary, width: 1.6)),
          prefixIconColor: scheme.primary,
          labelStyle: TextStyle(color: scheme.onSurfaceVariant),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14)),
      dialogTheme: DialogThemeData(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          backgroundColor: surface,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface)),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: ocean,
          foregroundColor: Colors.white,
          shape: shape,
          elevation: 3),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              backgroundColor: ocean,
              foregroundColor: Colors.white,
              minimumSize: const Size(64, 46),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)))),
      snackBarTheme:
          SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: shape),
    );
  }
}
