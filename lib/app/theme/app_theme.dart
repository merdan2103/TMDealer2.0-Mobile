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
    return ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: dark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FA),
        cardTheme: CardThemeData(color: scheme.surface, elevation: 1, margin: const EdgeInsets.symmetric(vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: scheme.outlineVariant))),
        inputDecorationTheme: InputDecorationTheme(border: const OutlineInputBorder(), filled: true, fillColor: scheme.surface, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: scheme.outlineVariant)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: scheme.primary, width: 2))),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(0, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)), elevation: 2, textStyle: const TextStyle(fontWeight: FontWeight.w700))),
        outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)), side: BorderSide(color: scheme.outlineVariant), textStyle: const TextStyle(fontWeight: FontWeight.w600))),
        textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(0, 42), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
      );
  }
}
