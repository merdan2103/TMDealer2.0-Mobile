import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:tmdealer_mobile/app/app.dart';
import 'package:tmdealer_mobile/app/localization/app_localizations.dart';
import 'package:tmdealer_mobile/app/theme/app_theme.dart';
import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/core/storage/token_store.dart';
import 'package:tmdealer_mobile/features/auth/application/auth_controller.dart';
import 'package:tmdealer_mobile/features/auth/data/auth_repository.dart';
import 'package:tmdealer_mobile/features/auth/presentation/auth_text.dart';
import 'package:tmdealer_mobile/features/auth/domain/auth_models.dart';
import 'package:tmdealer_mobile/features/warehouse/data/warehouse_repository.dart';
import 'package:tmdealer_mobile/features/public/presentation/public_home_page.dart';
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

  testWidgets('TMDealer Mobile starts on the public home page in Russian', (tester) async {
    await pumpApp(tester);

    expect(find.text('Проверяйте товар.'), findsOneWidget);
    expect(find.text('Сканировать камерой'), findsOneWidget);
    expect(find.text('Загрузить QR-файл'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
    expect(find.byKey(const Key('public-language-selector')), findsOneWidget);
    expect(find.text('Ru'), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsNothing);
  });

  testWidgets('public header exposes En Ru Tm language selector', (tester) async {
    Locale? selected;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authControllerProvider.overrideWith((ref) => _FakeAuthController())],
        child: MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.delegates,
          home: PublicHomePage(onLocaleChanged: (locale) => selected = locale, onThemeChanged: (_) {}),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('public-language-selector')));
    await tester.pumpAndSettle();
    expect(find.text('En'), findsOneWidget);
    expect(find.text('Ru'), findsNWidgets(2));
    expect(find.text('Tm'), findsOneWidget);
    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();
    expect(selected, const Locale('en'));
  });

  testWidgets('public mobile menu switches sections and closes after selection', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Открыть меню'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
    expect(find.byIcon(Icons.groups_outlined), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
    expect(find.byIcon(Icons.route_outlined), findsOneWidget);
    expect(find.byIcon(Icons.star_border), findsOneWidget);
    expect(find.byIcon(Icons.contact_page_outlined), findsOneWidget);
    expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
    expect(find.text('En / Ru / Tm'), findsNothing);
    expect(find.text('Партнёры'), findsOneWidget);
    await tester.tap(find.text('Партнёры'));
    await tester.pumpAndSettle();
    expect(find.text('Партнёры TMDealer'), findsOneWidget);
    expect(find.byTooltip('Открыть меню'), findsOneWidget);
  });

  testWidgets('mobile header keeps hamburger, logo and actions on one row', (tester) async {
    await tester.binding.setSurfaceSize(const Size(768, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpApp(tester);

    final languageRect = tester.getRect(find.byKey(const Key('public-language-selector')));
    final menuRect = tester.getRect(find.byKey(const Key('public-mobile-menu-toggle')));
    expect((menuRect.center.dy - languageRect.center.dy).abs(), lessThan(20));
    expect(menuRect.left, lessThan(languageRect.left));
  });

  testWidgets('public menu fits supported narrow widths', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [360.0, 390.0, 430.0]) {
      await tester.binding.setSurfaceSize(Size(width, 844));
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Открыть меню'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.groups_outlined), findsOneWidget);
      expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
      expect(find.text('En / Ru / Tm'), findsNothing);
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byIcon(Icons.groups_outlined))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('unauthenticated users can choose a theme from the public header', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    ThemeMode? selectedTheme;
    final controller = _FakeAuthController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authControllerProvider.overrideWith((ref) => controller)],
        child: MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.delegates,
          home: PublicHomePage(onLocaleChanged: (_) {}, onThemeChanged: (mode) => selectedTheme = mode),
        ),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Тема оформления'), findsOneWidget);
    await tester.tap(find.byTooltip('Тема оформления'));
    await tester.pumpAndSettle();
    expect(find.text('Тёмная'), findsOneWidget);
    await tester.tap(find.text('Тёмная'));
    await tester.pumpAndSettle();
    expect(selectedTheme, ThemeMode.dark);
  });

  testWidgets('all public sections are reachable from the mobile menu', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpApp(tester);
    final sections = <String>['Партнёры', 'О платформе', 'Как это работает', 'Возможности', 'Контакты'];
    for (final section in sections) {
      await tester.tap(find.byTooltip('Открыть меню'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(section));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Открыть меню'), findsOneWidget);
    }
  });

  testWidgets('public pages keep readable contrast in dark theme', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = _FakeAuthController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authControllerProvider.overrideWith((ref) => controller)],
        child: MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.delegates,
          home: PublicHomePage(onLocaleChanged: (_) {}, onThemeChanged: (_) {}),
        ),
      ),
    );
    await tester.pump();

    final scaffold = tester.widget<Scaffold>(find.byKey(const Key('public-home-scaffold')));
    expect(scaffold.backgroundColor, AppTheme.dark.scaffoldBackgroundColor);
    final heroTitle = tester.widget<Text>(find.text('Проверяйте товар.'));
    expect(heroTitle.style?.color, AppTheme.dark.colorScheme.onSurface);

    await tester.tap(find.byTooltip('Открыть меню'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Возможности'));
    await tester.pumpAndSettle();
    final sectionTitle = tester.widget<Text>(find.text('Возможности'));
    expect(sectionTitle.style?.color, AppTheme.dark.colorScheme.onSurface);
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
    await tester.tap(find.byTooltip('Меню аккаунта'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Личный кабинет'));
    await tester.pumpAndSettle();
    final scaffoldState = tester.state<ScaffoldState>(find.byKey(const Key('workspace-scaffold')));
    scaffoldState.openDrawer();
    await tester.pump();

    // The cabinet exposes this label in both the drawer and the workspace
    // content. Verify that the navigation item is present without relying on
    // a single global text match.
    expect(find.text('Мои товары'), findsAtLeastNWidgets(1));
    expect(find.text('QR-коды'), findsAtLeastNWidgets(1));
    expect(find.text('Склад'), findsAtLeastNWidgets(1));
    expect(find.text('Упаковки'), findsAtLeastNWidgets(1));
    expect(find.text('Передачи'), findsAtLeastNWidgets(1));
    expect(find.text('История'), findsAtLeastNWidgets(1));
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
