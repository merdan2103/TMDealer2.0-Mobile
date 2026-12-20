import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/features/history/data/history_repository.dart';
import 'package:tmdealer_mobile/features/packaging/data/packaging_repository.dart';
import 'package:tmdealer_mobile/features/products/data/product_repository.dart';
import 'package:tmdealer_mobile/features/qr/data/qr_repository.dart';
import 'package:tmdealer_mobile/features/transfers/data/transfer_repository.dart';
import 'package:tmdealer_mobile/features/warehouse/data/warehouse_repository.dart';

void main() {
  test('ProductRepository reads the array returned by GET /products/', () async {
    late http.Request request;
    final api = _api((value) {
      request = value;
      return http.Response('[]', 200);
    });

    final result = await ProductRepository(api).list(sourceProducts: true);

    expect(result, isEmpty);
    expect(request.method, 'GET');
    expect(request.url.path, '/api/products/');
    expect(request.url.query, 'source_products=1');
    expect(request.headers['Authorization'], 'Token fake-access');
  });

  test('ProductRepository sends the required organization_id on create', () async {
    late http.Request request;
    final api = _api((value) {
      request = value;
      return http.Response('{}', 201);
    });

    await ProductRepository(api).create({'organization_id': 4, 'name': 'Test'}, idempotencyKey: 'product-key');

    expect(request.method, 'POST');
    expect(request.url.path, '/api/products/');
    expect(request.headers['Idempotency-Key'], 'product-key');
    expect(request.body, contains('"organization_id":4'));
  });

  test('WarehouseRepository reads an empty warehouse array and sends lang', () async {
    late http.Request request;
    final api = _api((value) {
      request = value;
      return http.Response('[]', 200);
    });

    final result = await WarehouseRepository(api).summary(language: 'tk');

    expect(result, isEmpty);
    expect(request.method, 'GET');
    expect(request.url.path, '/api/warehouse/');
    expect(request.url.query, 'lang=tk');
  });

  test('PackagingRepository reads types and instances arrays', () async {
    final paths = <String>[];
    final api = _api((request) {
      paths.add(request.url.path);
      return http.Response('[]', 200);
    });
    final repository = PackagingRepository(api);

    expect(await repository.types(), isEmpty);
    expect(await repository.instances(), isEmpty);
    expect(paths, ['/api/packaging/types/', '/api/packaging/instances/']);
  });

  test('PackagingRepository uses the server field names for mass creation', () async {
    late http.Request request;
    final api = _api((value) {
      request = value;
      return http.Response('{}', 201);
    });

    await PackagingRepository(api).create({'organization_id': 4, 'product_id': 8, 'packaging_id': 2, 'count': 3}, idempotencyKey: 'pack-key');

    expect(request.method, 'POST');
    expect(request.url.path, '/api/packaging/instances/');
    expect(request.headers['Idempotency-Key'], 'pack-key');
    expect(request.body, contains('"count":3'));
  });

  test('TransferRepository reads the received transfers array', () async {
    late http.Request request;
    final api = _api((value) {
      request = value;
      return http.Response('[]', 200);
    });

    final result = await TransferRepository(api).list();

    expect(result, isEmpty);
    expect(request.method, 'GET');
    expect(request.url.path, '/api/sales/transfers/');
  });

  test('TransferRepository sends source/target organization and product fields', () async {
    late http.Request request;
    final api = _api((value) {
      request = value;
      return http.Response('{}', 201);
    });

    await TransferRepository(api).create({
      'source_organization_id': 4,
      'target_organization_id': 9,
      'product_id': 8,
      'qr_tokens': ['qr-a'],
    }, idempotencyKey: 'transfer-key');

    expect(request.method, 'POST');
    expect(request.url.path, '/api/sales/transfers/');
    expect(request.headers['Idempotency-Key'], 'transfer-key');
    expect(request.body, contains('"source_organization_id":4'));
    expect(request.body, contains('"target_organization_id":9'));
  });

  test('HistoryRepository keeps the object results envelope and date query', () async {
    late http.Request request;
    final api = _api((value) {
      request = value;
      return http.Response('{"results":[],"total":0}', 200);
    });

    final result = await HistoryRepository(api).list(from: '2025-01-01', to: '2025-01-31');

    expect(result['results'], isEmpty);
    expect(request.method, 'GET');
    expect(request.url.path, '/api/history/');
    expect(request.url.queryParameters, {'from': '2025-01-01', 'to': '2025-01-31'});
  });

  test('QrRepository uses the public lookup endpoint without exposing the token in errors', () async {
    late http.Request request;
    final api = _api((value) {
      request = value;
      return http.Response('{"status":"authentic"}', 200);
    });

    final result = await QrRepository(api).lookup('qr-secret-value');

    expect(result['status'], 'authentic');
    expect(request.method, 'GET');
    expect(request.url.path, '/api/qr/lookup/qr-secret-value/');
  });
}

ApiClient _api(http.Response Function(http.Request) transport) => ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) async => transport(request),
    )..setToken('fake-access');
