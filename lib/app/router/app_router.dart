import 'package:flutter/material.dart';

import '../../features/auth/presentation/auth_pages.dart';
import '../../features/public/presentation/public_home_page.dart';

class AppRouter {
  static const home = '/';
  static const auth = '/auth';

  static Route<void> onGenerateRoute(
    RouteSettings settings, {
    required ValueChanged<Locale> onLocaleChanged,
    required ValueChanged<ThemeMode> onThemeChanged,
  }) {
    switch (settings.name) {
      case auth:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => AuthGate(onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged),
        );
      case home:
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => PublicHomePage(onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged),
        );
    }
  }
}
