import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'localization/app_localizations.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class TMDealerApp extends StatefulWidget {
  const TMDealerApp({super.key});

  @override
  State<TMDealerApp> createState() => _TMDealerAppState();
}

class _TMDealerAppState extends State<TMDealerApp> {
  Locale _locale = const Locale('ru');
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _restoreLocale();
  }

  Future<void> _restoreLocale() async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString('tmdealer.language');
    final theme = preferences.getString('tmdealer.theme');
    if (!mounted) return;
    setState(() {
      if (value != null && AppLocalizations.supportedLocales.any((locale) => locale.languageCode == value)) _locale = Locale(value);
      _themeMode = switch (theme) { 'light' => ThemeMode.light, 'dark' => ThemeMode.dark, _ => ThemeMode.system };
    });
  }

  void _changeLocale(Locale locale) {
    setState(() => _locale = locale);
    SharedPreferences.getInstance().then((preferences) => preferences.setString('tmdealer.language', locale.languageCode));
  }

  void _changeTheme(ThemeMode mode) {
    setState(() => _themeMode = mode);
    SharedPreferences.getInstance().then((preferences) => preferences.setString('tmdealer.theme', mode.name));
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TMDealer 2.0 Mobile',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _themeMode,
        debugShowCheckedModeBanner: false,
        locale: _locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.delegates,
        onGenerateRoute: (settings) => AppRouter.onGenerateRoute(
          settings,
          onLocaleChanged: _changeLocale,
          onThemeChanged: _changeTheme,
        ),
        initialRoute: AppRouter.home,
      );
}
