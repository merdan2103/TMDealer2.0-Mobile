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

  Future<CurrentUser> updateProfile({required String firstName, required String lastName, String? email, Map<String, dynamic>? address, Map<String, dynamic>? preferences, String? avatarData, bool removeAvatar = false}) async {
    final response = await _api.patch('/auth/profile/', {
      'first_name': firstName,
      'last_name': lastName,
      if (email != null) 'email': email,
      if (address != null) 'address': address,
      if (preferences != null) 'preferences': preferences,
      if (avatarData != null) 'avatar_data': avatarData,
      if (removeAvatar) 'remove_avatar': true,
    });
    final rawUser = response['user'];
    return CurrentUser.fromJson(rawUser is Map<String, dynamic> ? rawUser : response);
  }

  Future<void> requestEmailVerification() async {
    await _api.post('/auth/email/request/', {});
  }

  Future<List<UserSessionInfo>> loadSessions() async {
    final response = await _api.get('/auth/sessions/');
    final values = response['sessions'];
    if (values is! List) return const [];
    return values.whereType<Map>().map((item) => UserSessionInfo.fromJson(Map<String, dynamic>.from(item))).toList(growable: false);
  }

  Future<void> revokeSession(String id) async => _api.post('/auth/sessions/$id/revoke/', {});
  Future<void> revokeOtherSessions() async => _api.post('/auth/sessions/revoke-others/', {});
  Future<void> logoutCurrent() async => _api.post('/auth/logout/', {});
}

class OtpRequestResult {
  const OtpRequestResult({required this.expiresIn, required this.retryAfter});

  final int expiresIn;
  final int retryAfter;
}
