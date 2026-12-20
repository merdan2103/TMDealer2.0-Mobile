import 'package:flutter/material.dart';

import '../../features/auth/presentation/auth_pages.dart';

class AppRouter {
  static const home = '/';

  static Route<void> onGenerateRoute(
    RouteSettings settings, {
    required ValueChanged<Locale> onLocaleChanged,
  }) {
    switch (settings.name) {
      case home:
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => AuthGate(onLocaleChanged: onLocaleChanged),
        );
    }
  }
}

class _Shell extends StatelessWidget {
  const _Shell({required this.onLocaleChanged});

  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context) => Scaffold(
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
        body: LayoutBuilder(
          builder: (context, constraints) => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth > 960 ? 960 : constraints.maxWidth,
              ),
              child: const _PlaceholderPage(),
            ),
          ),
        ),
      );
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage();

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Технический каркас готов. Пользовательские экраны появятся после утверждения API-контракта.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
}
