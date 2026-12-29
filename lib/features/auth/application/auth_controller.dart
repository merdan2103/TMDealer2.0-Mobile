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
  ref.read(apiClientProvider).setUnauthorizedHandler(controller.handleUnauthorized);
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
      final user = await _repository.loadProfile();
      if (user.isSuperuser) {
        await _clearSession();
        state = const AuthState(status: AuthStatus.signedOut, error: MobileAdminAccessException());
        return;
      }
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } on ApiError catch (error) {
      if (error.kind == ApiErrorKind.unauthorized) await _clearSession();
      state = AuthState(status: AuthStatus.signedOut, error: error.kind == ApiErrorKind.unauthorized ? const SessionRevokedException() : error);
    } catch (error) {
      state = AuthState(status: AuthStatus.signedOut, error: error);
    }
  }

  void cancelOtp() {
    if (state.status == AuthStatus.otpRequested) {
      state = AuthState(status: AuthStatus.signedOut, phone: state.phone);
    }
  }

  Future<void> requestOtp(String phone) async {
    if (_requestInFlight) return;
    _requestInFlight = true;
    final before = state;
    try {
      final result = await _repository.requestOtp(phone);
      if (state != before) return;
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
      _api.setToken(session.accessToken);
      final user = await _repository.loadProfile();
      if (user.isSuperuser) {
        await _clearSession();
        state = AuthState(status: AuthStatus.signedOut, phone: phone, error: const MobileAdminAccessException());
        return;
      }
      await _tokenStore.writeTokens(accessToken: session.accessToken, refreshToken: session.refreshToken);
      state = AuthState(status: AuthStatus.authenticated, phone: phone, user: user);
    } on ApiError catch (error) {
      if (error.kind == ApiErrorKind.unauthorized) await _clearSession();
      if (state.status == AuthStatus.otpRequested) state = state.copyWith(error: error);
    } catch (error) {
      if (state.status == AuthStatus.otpRequested) state = state.copyWith(error: error);
    } finally {
      _verifyInFlight = false;
    }
  }

  Future<void> logout() async {
    try { await _repository.logoutCurrent(); } catch (_) {}
    await _clearSession();
    state = const AuthState(status: AuthStatus.signedOut);
  }

  Future<void> handleUnauthorized() async {
    if (state.status == AuthStatus.signedOut) return;
    await _clearSession();
    state = const AuthState(status: AuthStatus.signedOut, error: SessionRevokedException());
  }

  Future<void> updateProfile({required String firstName, required String lastName, String? email, Map<String, dynamic>? address, Map<String, dynamic>? preferences, String? avatarData, bool removeAvatar = false}) async {
    try {
      final user = await _repository.updateProfile(firstName: firstName, lastName: lastName, email: email, address: address, preferences: preferences, avatarData: avatarData, removeAvatar: removeAvatar);
      state = state.copyWith(user: user, clearError: true);
    } catch (error) {
      state = state.copyWith(error: error);
      rethrow;
    }
  }

  Future<void> requestEmailVerification() => _repository.requestEmailVerification();

  Future<void> _clearSession() async {
    await _tokenStore.clear();
    _api.setToken(null);
  }
}
