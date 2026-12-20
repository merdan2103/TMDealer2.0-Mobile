import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tmdealer_mobile/app/app.dart';
import 'package:tmdealer_mobile/app/localization/app_localizations.dart';
import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/core/storage/token_store.dart';
import 'package:tmdealer_mobile/features/auth/application/auth_controller.dart';
import 'package:tmdealer_mobile/features/auth/data/auth_repository.dart';
import 'package:tmdealer_mobile/features/auth/presentation/auth_text.dart';

class _FakeTokenStore implements TokenStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String token) async {}
  @override
  Future<String?> readAccessToken() async => null;
  @override
  Future<String?> readRefreshToken() async => null;
  @override
  Future<void> writeTokens({required String accessToken, String? refreshToken}) async {}
  @override
  Future<void> clear() async {}
}

class _FakeAuthController extends AuthController {
  _FakeAuthController()
      : super(
          AuthRepository(ApiClient(baseUrl: 'https://example.invalid')),
          _FakeTokenStore(),
          ApiClient(baseUrl: 'https://example.invalid'),
        ) {
    state = const AuthState(status: AuthStatus.signedOut);
  }
}

class _LocaleHarness extends StatelessWidget {
  const _LocaleHarness({required this.locale});

  final Locale locale;

  @override
  Widget build(BuildContext context) => MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.delegates,
        home: Builder(
          builder: (context) => Scaffold(
            body: Text(AuthText.value(context, 'phoneTitle')),
          ),
        ),
      );
}

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    final controller = _FakeAuthController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authControllerProvider.overrideWith((ref) => controller)],
        child: const TMDealerApp(),
      ),
    );
    await tester.pump();
  }

  testWidgets('TMDealer Mobile shell starts in Russian', (tester) async {
    await pumpApp(tester);

    expect(find.text('Вход в TMDealer'), findsOneWidget);
    expect(find.text('Номер телефона'), findsOneWidget);
    expect(find.text('Получить код'), findsOneWidget);
    expect(find.byType(PopupMenuButton<Locale>), findsOneWidget);
  });

  testWidgets('Turkmen locale renders localized text without exception', (tester) async {
    await tester.pumpWidget(const _LocaleHarness(locale: Locale('tk')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('TMDealer-e giriş'), findsOneWidget);
  });

  testWidgets('English locale renders localized text without exception', (tester) async {
    await tester.pumpWidget(const _LocaleHarness(locale: Locale('en')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Sign in to TMDealer'), findsOneWidget);
  });

  testWidgets('Russian locale renders localized text without exception', (tester) async {
    await tester.pumpWidget(const _LocaleHarness(locale: Locale('ru')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Вход в TMDealer'), findsOneWidget);
  });
}
