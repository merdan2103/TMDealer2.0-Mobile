import 'package:flutter_test/flutter_test.dart';

import 'package:tmdealer_mobile/core/errors/api_error.dart';
import 'package:tmdealer_mobile/features/warehouse/data/warehouse_repository.dart';

void main() {
  test('warehouse loader retries once and coalesces concurrent initial requests', () async {
    var calls = 0;
    final loader = WarehouseInitialLoader(retryDelay: Duration.zero, sleeper: (_) async {});
    final diagnostics = <WarehouseLoadDiagnostic>[];

    Future<List<Map<String, dynamic>>> fetch() async {
      calls += 1;
      if (calls == 1) {
        throw const ApiError(kind: ApiErrorKind.network, message: 'temporary failure');
      }
      return const [];
    }

    final first = loader.load(fetch: fetch, onDiagnostic: diagnostics.add);
    final second = loader.load(fetch: fetch, onDiagnostic: diagnostics.add);
    expect(await first, isEmpty);
    expect(await second, isEmpty);
    expect(calls, 2);
    expect(diagnostics.first.attempt, 1);
    expect(diagnostics.first.kind, ApiErrorKind.network);
    expect(diagnostics.last.attempt, 2);
    expect(diagnostics.last.success, isTrue);
  });

  test('warehouse loader normalizes an unknown transport exception and retries', () async {
    var calls = 0;
    final loader = WarehouseInitialLoader(retryDelay: Duration.zero, sleeper: (_) async {});
    final diagnostics = <WarehouseLoadDiagnostic>[];

    Future<List<Map<String, dynamic>>> fetch() async {
      calls += 1;
      if (calls == 1) throw StateError('transport adapter failed');
      return const <Map<String, dynamic>>[{'name': 'Recovered stock'}];
    }

    final result = await loader.load(fetch: fetch, onDiagnostic: diagnostics.add);

    expect(result.single['name'], 'Recovered stock');
    expect(calls, 2);
    expect(diagnostics[0].kind, ApiErrorKind.network);
    expect(diagnostics[0].attempt, 1);
    expect(diagnostics[1].success, isTrue);
    expect(diagnostics[1].attempt, 2);
  });
}
