import '../../../core/network/api_client.dart';
import '../../../core/errors/api_error.dart';

class WarehouseRepository {
  const WarehouseRepository(this._api);
  final ApiClient _api;
  Future<List<Map<String, dynamic>>> summary({String language = 'ru'}) => _api.getList('/warehouse/?lang=${Uri.encodeQueryComponent(language)}');
  Future<Map<String, dynamic>> stock({required int productId, required int organizationId}) => _api.get('/packaging/stock/?product_id=$productId&organization_id=$organizationId');
}

typedef WarehouseFetch = Future<List<Map<String, dynamic>>> Function();
typedef WarehouseSleeper = Future<void> Function(Duration duration);
typedef WarehouseLoadDebugSink = void Function(WarehouseLoadDiagnostic diagnostic);

class WarehouseLoadDiagnostic {
  const WarehouseLoadDiagnostic({required this.endpoint, required this.attempt, this.kind, this.statusCode, this.success = false});
  final String endpoint;
  final int attempt;
  final ApiErrorKind? kind;
  final int? statusCode;
  final bool success;
}

class WarehouseInitialLoader {
  WarehouseInitialLoader({this.retryDelay = const Duration(milliseconds: 250), WarehouseSleeper? sleeper}) : _sleeper = sleeper ?? Future<void>.delayed;

  final Duration retryDelay;
  final WarehouseSleeper _sleeper;
  Future<List<Map<String, dynamic>>>? _inFlight;

  Future<List<Map<String, dynamic>>> load({required WarehouseFetch fetch, WarehouseLoadDebugSink? onDiagnostic}) {
    final current = _inFlight;
    if (current != null) return current;
    final operation = _loadWithRetry(fetch, onDiagnostic);
    late Future<List<Map<String, dynamic>>> guarded;
    guarded = operation.whenComplete(() {
      if (identical(_inFlight, guarded)) _inFlight = null;
    });
    _inFlight = guarded;
    return guarded;
  }

  Future<List<Map<String, dynamic>>> _loadWithRetry(WarehouseFetch fetch, WarehouseLoadDebugSink? onDiagnostic) async {
    try {
      final result = await fetch();
      onDiagnostic?.call(const WarehouseLoadDiagnostic(endpoint: '/api/warehouse/', attempt: 1, success: true));
      return result;
    } catch (error) {
      onDiagnostic?.call(_diagnostic(error, 1));
      if (!_isRetryable(error)) rethrow;
      await _sleeper(retryDelay);
      try {
        final result = await fetch();
        onDiagnostic?.call(const WarehouseLoadDiagnostic(endpoint: '/api/warehouse/', attempt: 2, success: true));
        return result;
      } catch (retryError) {
        onDiagnostic?.call(_diagnostic(retryError, 2));
        rethrow;
      }
    }
  }

  WarehouseLoadDiagnostic _diagnostic(Object error, int attempt) {
    final apiError = error is ApiError ? error : null;
    return WarehouseLoadDiagnostic(
      endpoint: apiError?.endpoint ?? '/api/warehouse/',
      attempt: attempt,
      kind: apiError?.kind,
      statusCode: apiError?.statusCode,
    );
  }

  bool _isRetryable(Object error) => error is ApiError &&
      (error.kind == ApiErrorKind.network || error.kind == ApiErrorKind.timeout || error.kind == ApiErrorKind.unauthorized);
}
