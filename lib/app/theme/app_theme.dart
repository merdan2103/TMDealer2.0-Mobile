import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get light => _theme(Brightness.light);
  static ThemeData get dark => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0D9B91), brightness: brightness).copyWith(
      primary: dark ? const Color(0xFF2DD4BF) : const Color(0xFF0D827A),
      onPrimary: dark ? const Color(0xFF062522) : Colors.white,
      surface: dark ? const Color(0xFF1E293B) : Colors.white,
      surfaceContainerHighest: dark ? const Color(0xFF263449) : const Color(0xFFF3F8F8),
    );
    const textTheme = TextTheme(
      displayLarge: TextStyle(fontFamily: 'Comfortaa', fontSize: 42, fontWeight: FontWeight.w700, height: 1.1, letterSpacing: -.8),
      displayMedium: TextStyle(fontFamily: 'Comfortaa', fontSize: 36, fontWeight: FontWeight.w700, height: 1.1, letterSpacing: -.6),
      headlineLarge: TextStyle(fontFamily: 'Comfortaa', fontSize: 32, fontWeight: FontWeight.w700, height: 1.12, letterSpacing: -.5),
      headlineMedium: TextStyle(fontFamily: 'Comfortaa', fontSize: 28, fontWeight: FontWeight.w700, height: 1.15, letterSpacing: -.4),
      headlineSmall: TextStyle(fontFamily: 'Comfortaa', fontSize: 24, fontWeight: FontWeight.w700, height: 1.18, letterSpacing: -.3),
      titleLarge: TextStyle(fontFamily: 'Comfortaa', fontSize: 20, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -.2),
      titleMedium: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, height: 1.25, letterSpacing: .1),
      titleSmall: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w700, height: 1.25, letterSpacing: .1),
      bodyLarge: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w400, height: 1.45, letterSpacing: .05),
      bodyMedium: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w400, height: 1.4, letterSpacing: .05),
      bodySmall: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w400, height: 1.35, letterSpacing: .1),
      labelLarge: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: .1),
      labelMedium: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: .2),
      labelSmall: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: .3),
    );
    return ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        fontFamily: 'Inter',
        textTheme: textTheme,
        scaffoldBackgroundColor: dark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FA),
        cardTheme: CardThemeData(color: scheme.surface, elevation: 1, margin: const EdgeInsets.symmetric(vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: scheme.outlineVariant))),
        inputDecorationTheme: InputDecorationTheme(border: const OutlineInputBorder(), filled: true, fillColor: scheme.surface, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: scheme.outlineVariant)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: scheme.primary, width: 2))),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(0, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)), elevation: 2, textStyle: const TextStyle(fontWeight: FontWeight.w700))),
        outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)), side: BorderSide(color: scheme.outlineVariant), textStyle: const TextStyle(fontWeight: FontWeight.w600))),
        textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(0, 42), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
      );
  }
}
