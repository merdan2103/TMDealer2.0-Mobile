import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:tmdealer_mobile/core/network/api_client.dart';
import 'package:tmdealer_mobile/features/qr/application/qr_scan_controller.dart';
import 'package:tmdealer_mobile/features/qr/data/qr_repository.dart';

void main() {
  test('new QR lookup invalidates an older result', () async {
    final first = Completer<http.Response>();
    final api = ApiClient(
      baseUrl: 'https://example.invalid/api',
      transport: (request) => request.url.path.endsWith('/first/') ? first.future : Future.value(http.Response('{"token":"second"}', 200)),
    );
    final controller = QrScanController(QrRepository(api));

    final oldLookup = controller.lookup('first');
    await controller.lookup('second');
    first.complete(http.Response('{"token":"first"}', 200));
    await oldLookup;

    expect(controller.state.token, 'second');
    expect(controller.state.result?['token'], 'second');
  });
}
