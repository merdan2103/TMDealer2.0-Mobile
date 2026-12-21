import 'dart:async';
import 'dart:io';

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

    try {
      await failing.get('/qr/lookup/secret-token/');
      fail('Expected ApiError');
    } on ApiError catch (error) {
      expect(error.statusCode, 404);
      final endpoint = error.endpoint ?? '';
      expect(endpoint, contains('/api/qr/lookup/'));
      expect(endpoint, contains('<redacted>'));
      expect(endpoint, isNot(contains('secret-token')));
      expect(error.toString(), isNot(contains('secret-token')));
    }
  });

  test('keeps the QR response body for diagnostics', () async {
    final client = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) async => http.Response(
        '{"found":false,"error":"This QR code is not registered with TMDealer."}',
        404,
      ),
    );

    try {
      await client.get('/qr/lookup/missing/');
      fail('Expected ApiError');
    } on ApiError catch (error) {
      expect(error.statusCode, 404);
      expect(error.responseBody, contains('not registered'));
    }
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

  for (final scenario in <({String name, Object error, ApiErrorKind kind})>[
    (name: 'SocketException', error: const SocketException('network is unreachable'), kind: ApiErrorKind.network),
    (name: 'TimeoutException', error: TimeoutException('request timeout'), kind: ApiErrorKind.timeout),
    (name: 'ClientException', error: http.ClientException('connection closed'), kind: ApiErrorKind.network),
    (name: 'connection reset', error: const HttpException('connection reset by peer'), kind: ApiErrorKind.network),
  ]) {
    test('maps ${scenario.name} to a safe transport ApiError', () async {
      final client = ApiClient(
        baseUrl: 'https://example.invalid/api',
        transport: (request) async => throw scenario.error,
      );

      try {
        await client.get('/warehouse/');
        fail('Expected ApiError');
      } on ApiError catch (error) {
        expect(error.kind, scenario.kind);
        expect(error.statusCode, isNull);
        expect(error.endpoint, '/api/warehouse/');
        expect(error.message, isNot(contains('network is unreachable')));
        expect(error.message, isNot(contains('connection reset by peer')));
      }
    });
  }

  test('normalizes a transport ApiError with unknown kind to network', () async {
    final client = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) async => throw const ApiError(
        kind: ApiErrorKind.unknown,
        message: 'transport failed',
      ),
    );

    try {
      await client.get('/warehouse/');
      fail('Expected ApiError');
    } on ApiError catch (error) {
      expect(error.kind, ApiErrorKind.network);
      expect(error.statusCode, isNull);
      expect(error.endpoint, '/api/warehouse/');
      expect(error.message, 'Network request failed');
    }
  });

  test('notifies the auth controller once when a token is rejected', () async {
    var callbacks = 0;
    final client = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) async => http.Response('{"error":"expired"}', 401),
    )..setToken('expired');
    client.setUnauthorizedHandler(() async => callbacks++);

    expect(client.get('/warehouse/'), throwsA(isA<ApiError>()));
    await Future<void>.delayed(Duration.zero);
    expect(callbacks, 1);
  });
}
