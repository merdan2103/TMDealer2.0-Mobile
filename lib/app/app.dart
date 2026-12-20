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
        onGenerateRoute: AppRouter.onGenerateRoute,
        initialRoute: AppRouter.home,
        builder: (context, child) => _Shell(
          onLocaleChanged: (locale) => setState(() => _locale = locale),
          child: child ?? const SizedBox.shrink(),
        ),
      );
}

class _Shell extends StatelessWidget {
  const _Shell({required this.child, required this.onLocaleChanged});

  final Widget child;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => Scaffold(
          appBar: AppBar(
            title: const Text('TMDealer 2.0'),
            actions: [
              PopupMenuButton<Locale>(
                tooltip: 'Language',
                onSelected: onLocaleChanged,
                itemBuilder: (context) => const [
                  PopupMenuItem(value: Locale('ru'), child: Text('Русский')),
                  PopupMenuItem(value: Locale('tk'), child: Text('Türkmençe')),
                  PopupMenuItem(value: Locale('en'), child: Text('English')),
                ],
              ),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth > 720 ? 960 : double.infinity,
              ),
              child: child,
            ),
          ),
        ),
      );
}
