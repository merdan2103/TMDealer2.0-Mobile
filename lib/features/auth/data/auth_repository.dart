import '../../../core/network/api_client.dart';
import '../domain/auth_models.dart';

class AuthRepository {
  const AuthRepository(this._api);
  final ApiClient _api;

  Future<OtpRequestResult> requestOtp(String phone) async {
    final response = await _api.post('/auth/request-otp/', {'phone': phone});
    return OtpRequestResult(
      expiresIn: (response['expires_in'] as num?)?.toInt() ?? 300,
      retryAfter: (response['retry_after'] as num?)?.toInt() ?? 30,
    );
  }

  Future<AuthSession> verifyOtp({required String phone, required String code}) async {
    final response = await _api.post('/auth/verify-otp/', {'phone': phone, 'code': code});
    final accessToken = response['token'] as String? ?? response['access_token'] as String?;
    if (accessToken == null || accessToken.isEmpty) throw const FormatException('Authentication response has no access token');
    return AuthSession(accessToken: accessToken, refreshToken: response['refresh_token'] as String?);
  }

  Future<CurrentUser> loadProfile() async {
    final response = await _api.get('/auth/profile/');
    final rawUser = response['user'];
    return CurrentUser.fromJson(rawUser is Map<String, dynamic> ? rawUser : response);
  }
}

class OtpRequestResult {
  const OtpRequestResult({required this.expiresIn, required this.retryAfter});

  final int expiresIn;
  final int retryAfter;
}
