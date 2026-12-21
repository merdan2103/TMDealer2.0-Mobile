import '../../../core/network/api_client.dart';
import '../domain/qr_token.dart';

class QrRepository {
  const QrRepository(this._api);
  final ApiClient _api;

  String normalize(String raw) => normalizeQrToken(raw, expectedOrigin: _origin);

  String get _origin => Uri.parse(_api.baseUrl).origin;

  Future<Map<String, dynamic>> lookup(String token) {
    final normalized = normalize(token);
    return _api.get('/qr/lookup/${Uri.encodeComponent(normalized)}/');
  }

  Future<Map<String, dynamic>> verifySale(String token) {
    final normalized = normalize(token);
    return _api.get('/sales/scan/${Uri.encodeComponent(normalized)}/');
  }
  Future<List<Map<String, dynamic>>> requests() => _api.getList('/qr/requests/');
  Future<List<Map<String, dynamic>>> eligibleProducts() => _api.getList('/qr/eligible-products/');
  Future<Map<String, dynamic>> limits() => _api.get('/qr/limits/');
  Future<Map<String, dynamic>> request({required int productId, required int quantity, String note = '', required String idempotencyKey}) => _api.post('/qr/requests/', {'product_id': productId, 'quantity': quantity, 'note': note}, idempotencyKey: idempotencyKey);
  Future<List<Map<String, dynamic>>> issuedCodes(int batchId) => _api.getList('/qr/admin/batches/$batchId/codes/');
}
