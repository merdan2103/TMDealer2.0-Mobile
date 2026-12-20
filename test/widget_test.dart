import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tmdealer_mobile/app/app.dart';
import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/core/storage/token_store.dart';
import 'package:tmdealer_mobile/features/auth/application/auth_controller.dart';
import 'package:tmdealer_mobile/features/auth/data/auth_repository.dart';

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

  Future<void> selectLanguage(WidgetTester tester, String language) async {
    await tester.tap(find.byType(PopupMenuButton<Locale>));
    await tester.pump();
    await tester.tap(find.text(language));
    await tester.pump();
    expect(tester.takeException(), isNull);
  }

  testWidgets('TMDealer Mobile shell starts in Russian', (tester) async {
    await pumpApp(tester);

    expect(find.text('Вход в TMDealer'), findsOneWidget);
    expect(find.text('Номер телефона'), findsOneWidget);
    expect(find.text('Получить код'), findsOneWidget);
    expect(find.byType(PopupMenuButton<Locale>), findsOneWidget);
  });

  testWidgets('language menu switches to Turkmen without localization exception', (tester) async {
    await pumpApp(tester);
    await selectLanguage(tester, 'Türkmençe');
    expect(find.text('TMDealer-e giriş'), findsOneWidget);
    expect(find.text('Telefon belgisi'), findsOneWidget);
  });

  testWidgets('language menu switches to English without localization exception', (tester) async {
    await pumpApp(tester);
    await selectLanguage(tester, 'English');
    expect(find.text('Sign in to TMDealer'), findsOneWidget);
    expect(find.text('Phone number'), findsOneWidget);
  });
}
