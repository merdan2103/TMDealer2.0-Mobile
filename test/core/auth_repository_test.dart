import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/features/auth/data/auth_repository.dart';

void main() {
  test('requests OTP through the current API endpoint', () async {
    late http.Request request;
    final api = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (value) async {
        request = value;
        return http.Response('{"expires_in":120}', 200);
      },
    );

    final seconds = await AuthRepository(api).requestOtp('+99365000000');

    expect(seconds, 120);
    expect(request.url.path, '/api/auth/request-otp/');
    expect(request.body, '{"phone":"+99365000000"}');
  });

  test('maps OTP verification token and profile', () async {
    var calls = 0;
    final api = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) async {
        calls++;
        if (request.url.path.endsWith('/verify-otp/')) return http.Response('{"token":"access","refresh_token":"refresh"}', 200);
        return http.Response('{"id":7,"phone":"+99365000000","first_name":"Ayna","organizations":[]}', 200);
      },
    );
    final repository = AuthRepository(api);

    final session = await repository.verifyOtp(phone: '+99365000000', code: '123456');
    final user = await repository.loadProfile();

    expect(session.accessToken, 'access');
    expect(session.refreshToken, 'refresh');
    expect(user.displayName, 'Ayna');
    expect(calls, 2);
  });
}
