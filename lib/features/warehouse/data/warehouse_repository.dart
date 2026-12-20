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

class WarehouseInitialLoader {
  WarehouseInitialLoader({this.retryDelay = const Duration(milliseconds: 250), WarehouseSleeper? sleeper}) : _sleeper = sleeper ?? Future<void>.delayed;

  final Duration retryDelay;
  final WarehouseSleeper _sleeper;
  Future<List<Map<String, dynamic>>>? _inFlight;

  Future<List<Map<String, dynamic>>> load({required WarehouseFetch fetch}) {
    final current = _inFlight;
    if (current != null) return current;
    final operation = _loadWithRetry(fetch);
    late Future<List<Map<String, dynamic>>> guarded;
    guarded = operation.whenComplete(() {
      if (identical(_inFlight, guarded)) _inFlight = null;
    });
    _inFlight = guarded;
    return guarded;
  }

  Future<List<Map<String, dynamic>>> _loadWithRetry(WarehouseFetch fetch) async {
    try {
      return await fetch();
    } catch (error) {
      if (!_isRetryable(error)) rethrow;
      await _sleeper(retryDelay);
      return fetch();
    }
  }

  bool _isRetryable(Object error) => error is ApiError &&
      (error.kind == ApiErrorKind.network || error.kind == ApiErrorKind.timeout || error.kind == ApiErrorKind.unauthorized);
}
