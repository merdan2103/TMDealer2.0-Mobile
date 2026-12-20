import '../../../core/network/api_client.dart';

class TransferRepository {
  const TransferRepository(this._api);
  final ApiClient _api;
  Future<List<Map<String, dynamic>>> list() => _api.getList('/sales/transfers/');
  Future<Map<String, dynamic>> create(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/sales/transfers/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> packagingTransfer(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/packaging/transfers/', body, idempotencyKey: idempotencyKey);
}
