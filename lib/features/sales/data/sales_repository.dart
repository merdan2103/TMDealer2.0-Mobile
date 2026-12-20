import '../../../core/network/api_client.dart';

class SalesRepository {
  const SalesRepository(this._api);
  final ApiClient _api;
  Future<Map<String, dynamic>> scan(String token) => _api.get('/sales/scan/${Uri.encodeComponent(token)}/');
  Future<Map<String, dynamic>> create(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/sales/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> confirm(int saleId, {required String qrToken, required String idempotencyKey}) => _api.post('/sales/$saleId/confirm/', {'qr_token': qrToken}, idempotencyKey: idempotencyKey);
}
