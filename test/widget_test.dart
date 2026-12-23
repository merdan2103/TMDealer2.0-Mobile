import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:tmdealer_mobile/app/app.dart';
import 'package:tmdealer_mobile/app/localization/app_localizations.dart';
import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/core/storage/token_store.dart';
import 'package:tmdealer_mobile/features/auth/application/auth_controller.dart';
import 'package:tmdealer_mobile/features/auth/data/auth_repository.dart';
import 'package:tmdealer_mobile/features/auth/presentation/auth_text.dart';
import 'package:tmdealer_mobile/features/auth/domain/auth_models.dart';
import 'package:tmdealer_mobile/features/warehouse/data/warehouse_repository.dart';
import 'package:tmdealer_mobile/features/workspace/presentation/workspace_pages.dart';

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

class _WarehouseTransport {
  final _requests = <Completer<http.Response>>[];

  int get calls => _requests.length;

  Future<http.Response> call(http.Request request) {
    final response = Completer<http.Response>();
    _requests.add(response);
    if (calls > 2) response.completeError(StateError('unexpected warehouse request'));
    return response.future;
  }

  Future<Completer<http.Response>> pendingRequest(WidgetTester tester, int number) async {
    // Drain the API and loader continuations without advancing the retry clock.
    await tester.idle();
    expect(calls, number, reason: 'Expected warehouse request #$number');
    expect(_requests.take(number - 1).every((r) => r.isCompleted), isTrue);
    expect(_requests.last.isCompleted, isFalse);
    return _requests.last;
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

  testWidgets('TMDealer Mobile starts on the public Vista home in Russian', (tester) async {
    await pumpApp(tester);

    expect(find.text('TMDealer'), findsWidgets);
    expect(
      find.byWidgetPredicate((widget) => widget is RichText && widget.text.toPlainText().contains('Проверяйте подлинность.')),
      findsOneWidget,
    );
    expect(find.text('Сканировать QR-код'), findsOneWidget);
    expect(find.byType(PopupMenuButton<Locale>), findsOneWidget);
  });

  testWidgets('Vista header reacts to an in-place authenticated state', (tester) async {
    final controller = _FakeAuthController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authControllerProvider.overrideWith((ref) => controller)],
        child: const TMDealerApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Войти'), findsOneWidget);
    controller.state = const AuthState(
      status: AuthStatus.authenticated,
      user: CurrentUser(id: 7, phone: '+99365000007', firstName: 'Ayna'),
    );
    await tester.pump();

    expect(find.text('Войти'), findsNothing);
    expect(find.byTooltip('Меню аккаунта'), findsOneWidget);
    await tester.tap(find.byTooltip('Меню аккаунта'));
    await tester.pumpAndSettle();
    expect(find.text('Личный кабинет'), findsOneWidget);
    await tester.tap(find.text('Личный кабинет'));
    await tester.pumpAndSettle();
    expect(find.text('Обзор'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Меню аккаунта'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();
    expect(find.text('Войти'), findsOneWidget);
  });

  testWidgets('Turkmen locale renders localized text without exception', (tester) async {
    await tester.pumpWidget(const _LocaleHarness(locale: Locale('tk')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('TMDealer-e giriş'), findsOneWidget);
  });

  testWidgets('Vista mobile menu navigates home and uses color-only selection', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    for (final label in ['Главная', 'Как это работает', 'Возможности', 'О платформе', 'Партнёры', 'Контакты']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.byIcon(Icons.circle_outlined), findsNothing);

    const menuLabels = ['Главная', 'Как это работает', 'Возможности', 'О платформе', 'Партнёры', 'Контакты'];
    for (final label in menuLabels) {
      if (label != 'Главная') {
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      if (label == 'Главная') {
        expect(
          find.byWidgetPredicate((widget) => widget is RichText && widget.text.toPlainText().contains('Проверяйте подлинность.')),
          findsOneWidget,
        );
      } else {
        expect(find.text(label), findsWidgets);
      }
    }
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
    await tester.binding.setSurfaceSize(const Size(390, 844));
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
    // Authenticated users now start on the public Vista home. Open the
    // account menu and enter the cabinet before checking its drawer.
    await tester.tap(find.byTooltip('Меню аккаунта'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Личный кабинет'));
    await tester.pumpAndSettle();
    final scaffoldState = tester.state<ScaffoldState>(find.byKey(const Key('workspace-scaffold')));
    scaffoldState.openDrawer();
    await tester.pump();

    expect(find.text('Мои товары'), findsOneWidget);
    expect(find.text('QR-коды'), findsOneWidget);
    expect(find.text('Склад'), findsOneWidget);
    expect(find.text('Упаковки'), findsOneWidget);
    expect(find.text('Передачи'), findsOneWidget);
    expect(find.text('История'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('warehouse retries a transient initial failure without showing an error', (tester) async {
    final transport = _WarehouseTransport();
    final api = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: transport.call,
    )..setToken('fake-access');
    final user = const CurrentUser(id: 10, phone: '+99365000010', role: 'manufacturer', organizations: [OrganizationSummary(id: 10, name: 'Factory', kind: 'manufacturer')]);
    final controller = _FakeAuthController(AuthState(status: AuthStatus.authenticated, user: user));
    final loader = WarehouseInitialLoader(retryDelay: Duration.zero, sleeper: (_) async {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith((ref) => controller),
          apiClientProvider.overrideWithValue(api),
          fullWarehouseRepositoryProvider.overrideWithValue(WarehouseRepository(api)),
          warehouseInitialLoaderProvider.overrideWithValue(loader),
        ],
        child: const MaterialApp(home: Scaffold(body: FullWarehousePage())),
      ),
    );
    final firstResponse = await transport.pendingRequest(tester, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    firstResponse.completeError(const SocketException('temporary network failure'));
    final secondResponse = await transport.pendingRequest(tester, 2);
    await tester.pump();
    expect(find.byType(MobileErrorView), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    secondResponse.complete(http.Response('[{"name":"Recovered stock","total":1,"available":1,"packed":0,"reserved":0}]', 200));
    await tester.pumpAndSettle();
    expect(transport.calls, 2);

    expect(find.byType(MobileErrorView), findsNothing);
    expect(find.text('Не удалось выполнить запрос'), findsNothing);
    expect(find.text('Recovered stock'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('warehouse retries an unknown transport failure and shows data', (tester) async {
    final transport = _WarehouseTransport();
    final api = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: transport.call,
    )..setToken('fake-access');
    const user = CurrentUser(id: 12, phone: '+99365000012', role: 'manufacturer', organizations: [OrganizationSummary(id: 12, name: 'Factory', kind: 'manufacturer')]);
    final controller = _FakeAuthController(const AuthState(status: AuthStatus.authenticated, user: user));
    final loader = WarehouseInitialLoader(retryDelay: Duration.zero, sleeper: (_) async {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith((ref) => controller),
          apiClientProvider.overrideWithValue(api),
          fullWarehouseRepositoryProvider.overrideWithValue(WarehouseRepository(api)),
          warehouseInitialLoaderProvider.overrideWithValue(loader),
        ],
        child: const MaterialApp(home: Scaffold(body: FullWarehousePage())),
      ),
    );
    final firstResponse = await transport.pendingRequest(tester, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    firstResponse.completeError(StateError('transport adapter failed'));
    final secondResponse = await transport.pendingRequest(tester, 2);
    await tester.pump();
    expect(find.byType(MobileErrorView), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    secondResponse.complete(http.Response('[{"name":"Recovered after transport failure"}]', 200));
    await tester.pumpAndSettle();
    expect(transport.calls, 2);

    expect(find.byType(MobileErrorView), findsNothing);
    expect(find.text('Recovered after transport failure'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('warehouse keeps manual retry after a non-retryable initial error', (tester) async {
    final transport = _WarehouseTransport();
    final api = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: transport.call,
    )..setToken('fake-access');
    const user = CurrentUser(id: 11, phone: '+99365000011', role: 'manufacturer', organizations: [OrganizationSummary(id: 11, name: 'Factory', kind: 'manufacturer')]);
    final controller = _FakeAuthController(const AuthState(status: AuthStatus.authenticated, user: user));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith((ref) => controller),
          apiClientProvider.overrideWithValue(api),
          fullWarehouseRepositoryProvider.overrideWithValue(WarehouseRepository(api)),
        ],
        child: const MaterialApp(home: Scaffold(body: FullWarehousePage())),
      ),
    );
    final firstResponse = await transport.pendingRequest(tester, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    firstResponse.complete(http.Response('{"error":"forbidden"}', 403));
    await tester.pumpAndSettle();
    expect(transport.calls, 1);
    expect(find.byType(MobileErrorView), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    final secondResponse = await transport.pendingRequest(tester, 2);
    await tester.pump();
    expect(find.byType(MobileErrorView), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    secondResponse.complete(http.Response('[]', 200));
    await tester.pumpAndSettle();
    expect(transport.calls, 2);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.byType(MobileErrorView), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
