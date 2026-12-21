import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/features/qr/data/qr_repository.dart';
import 'package:tmdealer_mobile/features/qr/domain/qr_token.dart';
import 'package:tmdealer_mobile/features/sales/data/sales_repository.dart';

void main() {
  test('normalizes the web unit QR URL and ignores query and fragment', () {
    expect(
      normalizeQrToken(
        'https://tmdealer.nstruebel.com/api/qr/verify/abc-123/?utm_source=qr#result',
      ),
      'abc-123',
    );
  });

  test('normalizes a web packaging QR URL', () {
    expect(
      normalizeQrToken('https://tmdealer.nstruebel.com/api/packaging/verify/package_42/'),
      'package_42',
    );
  });

  test('keeps a raw UUID/token unchanged and rejects another origin', () {
    expect(normalizeQrToken('550e8400-e29b-41d4-a716-446655440000'), '550e8400-e29b-41d4-a716-446655440000');
    expect(
      () => normalizeQrToken(
        'https://evil.example/api/qr/verify/abc/',
        expectedOrigin: 'https://tmdealer.nstruebel.com',
      ),
      throwsA(isA<QrTokenException>().having((error) => error.code, 'code', QrTokenError.wrongSite)),
    );
  });

  test('repository sends only the token to the lookup endpoint', () async {
    late http.Request request;
    final api = ApiClient(
      baseUrl: 'https://tmdealer.nstruebel.com/api',
      transport: (value) async {
        request = value;
        return http.Response('{"found":true}', 200);
      },
    );

    await QrRepository(api).lookup('https://tmdealer.nstruebel.com/api/qr/verify/abc-123/');

    expect(request.url.path, '/api/qr/lookup/abc-123/');
  });

  test('sales scan uses the same normalized token algorithm', () async {
    late http.Request request;
    final api = ApiClient(
      baseUrl: 'https://tmdealer.nstruebel.com/api',
      transport: (value) async {
        request = value;
        return http.Response('{}', 200);
      },
    );

    await SalesRepository(api).scan('https://tmdealer.nstruebel.com/api/packaging/verify/package_42/?v=1');

    expect(request.url.path, '/api/sales/scan/package_42/');
  });
}
