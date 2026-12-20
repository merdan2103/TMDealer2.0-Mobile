import 'package:flutter/material.dart';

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
  Widget build(BuildContext context) => MaterialApp(
        title: 'TMDealer 2.0 Mobile',
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        locale: _locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.delegates,
        onGenerateRoute: (settings) => AppRouter.onGenerateRoute(
          settings,
          onLocaleChanged: (locale) => setState(() => _locale = locale),
        ),
        initialRoute: AppRouter.home,
      );
}
