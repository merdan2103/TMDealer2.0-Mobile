import 'dart:convert';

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
import 'package:tmdealer_mobile/features/auth/domain/auth_models.dart';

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
  _FakeAuthController([AuthState? initialState])
      : super(
          AuthRepository(ApiClient(baseUrl: 'https://example.invalid')),
          _FakeTokenStore(),
          ApiClient(baseUrl: 'https://example.invalid'),
        ) {
    state = initialState ?? const AuthState(status: AuthStatus.signedOut);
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

  testWidgets('manufacturer drawer contains role sections', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final user = CurrentUser.fromJson(jsonDecode('''
      {
        "id": 1,
        "phone": "+99365000000",
        "first_name": "Ayna",
        "role": "admin",
        "organizations": [
          {
            "id": 1,
            "name": "TMDealer Test Manufacturer",
            "organization_type": "manufacturer",
            "role": "admin"
          }
        ]
      }
    ''') as Map<String, dynamic>);
    final controller = _FakeAuthController(AuthState(status: AuthStatus.authenticated, user: user));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authControllerProvider.overrideWith((ref) => controller)],
        child: const TMDealerApp(),
      ),
    );
    await tester.pump();
    final scaffold = find.byType(Scaffold).first;
    final openDrawerTooltip = MaterialLocalizations.of(tester.element(scaffold)).openAppDrawerTooltip;
    await tester.tap(find.byTooltip(openDrawerTooltip));
    await tester.pump();

    expect(find.text('Мои товары'), findsOneWidget);
    expect(find.text('QR-коды'), findsOneWidget);
    expect(find.text('Склад'), findsOneWidget);
    expect(find.text('Упаковки'), findsOneWidget);
    expect(find.text('Передачи'), findsOneWidget);
    expect(find.text('История'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
