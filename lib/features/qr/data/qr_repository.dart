import '../../../core/network/api_client.dart';

class QrRepository {
  const QrRepository(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> lookup(String token) => _api.get('/qr/lookup/${Uri.encodeComponent(token)}/');
  Future<Map<String, dynamic>> verifySale(String token) => _api.get('/sales/scan/${Uri.encodeComponent(token)}/');
  Future<List<Map<String, dynamic>>> requests() => _api.getList('/qr/requests/');
  Future<List<Map<String, dynamic>>> eligibleProducts() => _api.getList('/qr/eligible-products/');
  Future<Map<String, dynamic>> limits() => _api.get('/qr/limits/');
  Future<List<Map<String, dynamic>>> request({required int productId, required int quantity, String note = '', required String idempotencyKey}) => _api.postList('/qr/requests/', {'product_id': productId, 'quantity': quantity, 'note': note}, idempotencyKey: idempotencyKey);
  Future<List<Map<String, dynamic>>> issuedCodes(int batchId) => _api.getList('/qr/admin/batches/$batchId/codes/');
}
