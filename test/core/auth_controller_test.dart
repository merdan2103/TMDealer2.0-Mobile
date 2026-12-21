import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/core/storage/token_store.dart';
import 'package:tmdealer_mobile/features/auth/application/auth_controller.dart';
import 'package:tmdealer_mobile/features/auth/data/auth_repository.dart';
import 'package:tmdealer_mobile/features/auth/domain/auth_models.dart';

class FakeTokenStore implements TokenStore {
  String? access;
  String? refresh;
  @override
  Future<String?> read() async => access;
  @override
  Future<void> write(String token) async => access = token;
  @override
  Future<String?> readAccessToken() async => access;
  @override
  Future<String?> readRefreshToken() async => refresh;
  @override
  Future<void> writeTokens({required String accessToken, String? refreshToken}) async {
    access = accessToken;
    refresh = refreshToken;
  }
  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}

class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository({this.profile = const CurrentUser(id: 1, phone: '+99365000000', firstName: 'Ayna')}) : super(ApiClient(baseUrl: 'https://example.invalid'));
  final CurrentUser profile;
  @override
  Future<int> requestOtp(String phone) async => 300;
  @override
  Future<AuthSession> verifyOtp({required String phone, required String code}) async => const AuthSession(accessToken: 'access', refreshToken: 'refresh');
  @override
  Future<CurrentUser> loadProfile() async => profile;
}

void main() {
  test('controller requests OTP, verifies, restores and logs out', () async {
    final store = FakeTokenStore();
    final api = ApiClient(
      baseUrl: 'https://example.invalid',
      transport: (_) async => http.Response('{}', 200),
    );
    final controller = AuthController(FakeAuthRepository(), store, api);

    await controller.requestOtp('+99365000000');
    expect(controller.state.status, AuthStatus.otpRequested);
    await controller.verifyOtp('123456');
    expect(controller.state.status, AuthStatus.authenticated);
    expect(store.access, 'access');

    final restored = AuthController(FakeAuthRepository(), store, api);
    await restored.restoreSession();
    expect(restored.state.status, AuthStatus.authenticated);
    await restored.logout();
    expect(restored.state.status, AuthStatus.signedOut);
    expect(store.access, isNull);
  });

  test('does not persist or open a mobile session for an administrator', () async {
    final store = FakeTokenStore();
    final api = ApiClient(
      baseUrl: 'https://example.invalid',
      transport: (_) async => http.Response('{}', 200),
    );
    final controller = AuthController(
      FakeAuthRepository(profile: const CurrentUser(id: 9, phone: '+99365000009', isSuperuser: true)),
      store,
      api,
    );

    await controller.requestOtp('+99365000009');
    await controller.verifyOtp('123456');

    expect(controller.state.status, AuthStatus.signedOut);
    expect(controller.state.error, isA<MobileAdminAccessException>());
    expect(store.access, isNull);
    expect(api.hasToken, isFalse);
  });

  test('clears a stored administrator session during restore', () async {
    final store = FakeTokenStore()..access = 'admin-access';
    final api = ApiClient(
      baseUrl: 'https://example.invalid',
      transport: (_) async => http.Response('{}', 200),
    );
    final controller = AuthController(
      FakeAuthRepository(profile: const CurrentUser(id: 9, phone: '+99365000009', isSuperuser: true)),
      store,
      api,
    );

    await controller.restoreSession();

    expect(controller.state.status, AuthStatus.signedOut);
    expect(controller.state.error, isA<MobileAdminAccessException>());
    expect(store.access, isNull);
    expect(api.hasToken, isFalse);
  });
}
