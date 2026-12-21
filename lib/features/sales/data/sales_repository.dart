import '../../../core/network/api_client.dart';
import '../../qr/domain/qr_token.dart';

class SalesRepository {
  const SalesRepository(this._api);
  final ApiClient _api;
  String normalize(String raw) => normalizeQrToken(raw, expectedOrigin: Uri.parse(_api.baseUrl).origin);

  Future<Map<String, dynamic>> scan(String token) {
    final normalized = normalize(token);
    return _api.get('/sales/scan/${Uri.encodeComponent(normalized)}/');
  }
  Future<Map<String, dynamic>> create(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/sales/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> confirm(int saleId, {required String qrToken, required String idempotencyKey}) => _api.post('/sales/$saleId/confirm/', {'qr_token': normalize(qrToken)}, idempotencyKey: idempotencyKey);
}
