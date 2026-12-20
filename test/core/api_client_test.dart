import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tmdealer_mobile/core/errors/api_error.dart';
import 'package:tmdealer_mobile/core/network/api_client.dart';

void main() {
  test('adds auth and idempotency headers and decodes JSON', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) async {
        captured = request;
        return http.Response('{"ok":true}', 200);
      },
    )..setToken('test-token');

    final result = await client.post('/sales/', {'value': 1}, idempotencyKey: 'key-1');

    expect(result['ok'], true);
    expect(captured.headers['Authorization'], 'Token test-token');
    expect(captured.headers['Idempotency-Key'], 'key-1');
  });

  test('decodes JSON arrays and exposes safe endpoint/status diagnostics', () async {
    final client = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) async => http.Response('[]', 200),
    );

    expect(await client.getList('/products/'), isEmpty);

    final failing = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) async => http.Response('{"error":"not found"}', 404),
    );

    await expectLater(
      failing.get('/qr/lookup/secret-token/'),
      throwsA(
        isA<ApiError>()
            .having((error) => error.statusCode, 'status', 404)
            .having((error) => error.endpoint, 'endpoint', '/qr/lookup/<redacted>'),
      ),
    );
  });

  test('postList decodes list responses and preserves idempotency', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) async {
        captured = request;
        return http.Response('[{"id":7}]', 201);
      },
    );

    final result = await client.postList('/qr/requests/', {'product_id': 7}, idempotencyKey: 'qr-request-1');

    expect(result.single['id'], 7);
    expect(captured.method, 'POST');
    expect(captured.headers['Idempotency-Key'], 'qr-request-1');
    expect(captured.url.path, '/api/qr/requests/');
  });
}
