import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/api_error.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_store.dart';
import '../data/auth_repository.dart';
import '../domain/auth_models.dart';

const otpResendCooldownSeconds = 30;

int otpResendSecondsRemaining(DateTime? availableAt, DateTime now) {
  if (availableAt == null) return 0;
  return availableAt.difference(now).inSeconds.clamp(0, 3600).toInt();
}

enum AuthStatus { restoring, signedOut, otpRequested, authenticated }

class AuthState {
  const AuthState({required this.status, this.phone = '', this.expiresAt, this.resendAvailableAt, this.user, this.error});
  final AuthStatus status;
  final String phone;
  final DateTime? expiresAt;
  final DateTime? resendAvailableAt;
  final CurrentUser? user;
  final Object? error;

  AuthState copyWith({AuthStatus? status, String? phone, DateTime? expiresAt, DateTime? resendAvailableAt, CurrentUser? user, Object? error, bool clearError = false}) => AuthState(
        status: status ?? this.status,
        phone: phone ?? this.phone,
        expiresAt: expiresAt ?? this.expiresAt,
        resendAvailableAt: resendAvailableAt ?? this.resendAvailableAt,
        user: user ?? this.user,
        error: clearError ? null : error ?? this.error,
      );
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(baseUrl: AppConfig.development.baseUrl));
final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());
final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiClientProvider)));

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  final controller = AuthController(ref.watch(authRepositoryProvider), ref.watch(tokenStoreProvider), ref.watch(apiClientProvider));
  controller.restoreSession();
  return controller;
});

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repository, this._tokenStore, this._api) : super(const AuthState(status: AuthStatus.restoring));
  final AuthRepository _repository;
  final TokenStore _tokenStore;
  final ApiClient _api;
  bool _requestInFlight = false;
  bool _verifyInFlight = false;

  Future<void> restoreSession() async {
    try {
      final token = await _tokenStore.readAccessToken();
      if (token == null || token.isEmpty) {
        state = const AuthState(status: AuthStatus.signedOut);
        return;
      }
      _api.setToken(token);
      state = AuthState(status: AuthStatus.authenticated, user: await _repository.loadProfile());
    } on ApiError catch (error) {
      if (error.kind == ApiErrorKind.unauthorized) await _clearSession();
      state = AuthState(status: AuthStatus.signedOut, error: error);
    } catch (error) {
      state = AuthState(status: AuthStatus.signedOut, error: error);
    }
  }

  Future<void> requestOtp(String phone) async {
    if (_requestInFlight) return;
    _requestInFlight = true;
    try {
      final result = await _repository.requestOtp(phone);
      final now = DateTime.now();
      state = AuthState(
        status: AuthStatus.otpRequested,
        phone: phone,
        expiresAt: now.add(Duration(seconds: result.expiresIn)),
        resendAvailableAt: now.add(const Duration(seconds: otpResendCooldownSeconds)),
      );
    } on ApiError catch (error) {
      if (state.status == AuthStatus.otpRequested && state.phone == phone && error.kind == ApiErrorKind.rateLimited) {
        final retryAfter = (error.retryAfter ?? otpResendCooldownSeconds).clamp(1, 3600).toInt();
        state = state.copyWith(
          resendAvailableAt: DateTime.now().add(Duration(seconds: retryAfter)),
          error: error,
        );
      } else if (state.status == AuthStatus.otpRequested && state.phone == phone) {
        state = state.copyWith(error: error);
      } else {
        state = AuthState(status: AuthStatus.signedOut, phone: phone, error: error);
      }
    } catch (error) {
      if (state.status == AuthStatus.otpRequested && state.phone == phone) {
        state = state.copyWith(error: error);
      } else {
        state = AuthState(status: AuthStatus.signedOut, phone: phone, error: error);
      }
    } finally {
      _requestInFlight = false;
    }
  }

  Future<void> verifyOtp(String code) async {
    if (_verifyInFlight) return;
    _verifyInFlight = true;
    final phone = state.phone;
    try {
      final session = await _repository.verifyOtp(phone: phone, code: code);
      await _tokenStore.writeTokens(accessToken: session.accessToken, refreshToken: session.refreshToken);
      _api.setToken(session.accessToken);
      state = AuthState(status: AuthStatus.authenticated, phone: phone, user: await _repository.loadProfile());
    } on ApiError catch (error) {
      if (error.kind == ApiErrorKind.unauthorized) await _clearSession();
      state = AuthState(status: AuthStatus.otpRequested, phone: phone, error: error);
    } catch (error) {
      state = AuthState(status: AuthStatus.otpRequested, phone: phone, error: error);
    } finally {
      _verifyInFlight = false;
    }
  }

  void cancelOtp() => state = const AuthState(status: AuthStatus.signedOut);

  Future<void> logout() async {
    await _clearSession();
    state = const AuthState(status: AuthStatus.signedOut);
  }

  Future<void> _clearSession() async {
    await _tokenStore.clear();
    _api.setToken(null);
  }
}
