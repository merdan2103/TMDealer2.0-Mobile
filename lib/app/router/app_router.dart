import 'package:flutter/material.dart';

import '../../features/auth/presentation/auth_pages.dart';

class AppRouter {
  static const home = '/';

  static Route<void> onGenerateRoute(
    RouteSettings settings, {
    required ValueChanged<Locale> onLocaleChanged,
    required ValueChanged<ThemeMode> onThemeChanged,
  }) {
    switch (settings.name) {
      case home:
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => AuthGate(onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged),
        );
    }
  }
}
