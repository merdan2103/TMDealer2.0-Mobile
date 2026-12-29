import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/core/errors/api_error.dart';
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
  OtpRequestResult otpResult = const OtpRequestResult(expiresIn: 300, retryAfter: 30);
  ApiError? otpError;
  @override
  Future<OtpRequestResult> requestOtp(String phone) async {
    if (otpError != null) throw otpError!;
    return otpResult;
  }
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
    final now = DateTime.now();
    expect(controller.state.expiresAt!.difference(now).inSeconds, inInclusiveRange(299, 300));
    expect(controller.state.resendAvailableAt!.difference(now).inSeconds, inInclusiveRange(29, 30));
    expect(otpResendSecondsRemaining(now.add(const Duration(seconds: 30)), now), 30);
    expect(otpResendSecondsRemaining(now.add(const Duration(seconds: 30)), now.add(const Duration(seconds: 30))), 0);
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

  test('uses retry_after for a resend rate limit and keeps the OTP screen', () async {
    final store = FakeTokenStore();
    final api = ApiClient(baseUrl: 'https://example.invalid');
    final repository = FakeAuthRepository();
    final controller = AuthController(repository, store, api);

    await controller.requestOtp('+99365000000');
    repository.otpError = const ApiError(kind: ApiErrorKind.rateLimited, message: 'limited', statusCode: 429, retryAfter: 17);
    await controller.requestOtp('+99365000000');

    expect(controller.state.status, AuthStatus.otpRequested);
    expect(controller.state.resendAvailableAt!.difference(DateTime.now()).inSeconds, inInclusiveRange(16, 17));
  });
}
