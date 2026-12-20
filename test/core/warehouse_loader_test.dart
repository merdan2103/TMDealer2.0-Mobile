import 'package:flutter_test/flutter_test.dart';

import 'package:tmdealer_mobile/core/errors/api_error.dart';
import 'package:tmdealer_mobile/features/warehouse/data/warehouse_repository.dart';

void main() {
  test('warehouse loader retries once and coalesces concurrent initial requests', () async {
    var calls = 0;
    final loader = WarehouseInitialLoader(retryDelay: Duration.zero, sleeper: (_) async {});

    Future<List<Map<String, dynamic>>> fetch() async {
      calls += 1;
      if (calls == 1) {
        throw const ApiError(kind: ApiErrorKind.network, message: 'temporary failure');
      }
      return const [];
    }

    final first = loader.load(fetch: fetch);
    final second = loader.load(fetch: fetch);
    expect(await first, isEmpty);
    expect(await second, isEmpty);
    expect(calls, 2);
  });
}
