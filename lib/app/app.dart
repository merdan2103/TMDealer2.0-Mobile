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

  @override
  void initState() {
    super.initState();
    _restoreLocale();
  }

  Future<void> _restoreLocale() async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString('tmdealer.language');
    if (!mounted || value == null || !AppLocalizations.supportedLocales.any((locale) => locale.languageCode == value)) return;
    setState(() => _locale = Locale(value));
  }

  void _changeLocale(Locale locale) {
    setState(() => _locale = locale);
    SharedPreferences.getInstance().then((preferences) => preferences.setString('tmdealer.language', locale.languageCode));
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TMDealer 2.0 Mobile',
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        locale: _locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.delegates,
        onGenerateRoute: (settings) => AppRouter.onGenerateRoute(
          settings,
          onLocaleChanged: _changeLocale,
        ),
        initialRoute: AppRouter.home,
      );
}
