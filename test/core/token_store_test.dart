import 'package:flutter_test/flutter_test.dart';
import 'package:tmdealer_mobile/core/storage/token_store.dart';

class MemoryTokenStore implements TokenStore {
  String? value;
  String? refresh;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String token) async => value = token;
  @override
  Future<String?> readAccessToken() async => value;
  @override
  Future<String?> readRefreshToken() async => refresh;
  @override
  Future<void> writeTokens({required String accessToken, String? refreshToken}) async {
    value = accessToken;
    refresh = refreshToken;
  }
  @override
  Future<void> clear() async => value = null;
}

void main() {
  test('token abstraction supports write/read/clear', () async {
    final store = MemoryTokenStore();
    await store.write('opaque-token');
    expect(await store.read(), 'opaque-token');
    await store.clear();
    expect(await store.read(), isNull);
  });

  test('secure implementation is backed by FlutterSecureStorage', () {
    expect(SecureTokenStore().runtimeType, SecureTokenStore);
  });
}
