import '../../../core/network/api_client.dart';

class ProductRepository {
  const ProductRepository(this._api);
  final ApiClient _api;
  Future<Map<String, dynamic>> list({bool sourceProducts = false}) => _api.get('/products/${sourceProducts ? '?source_products=1' : ''}');
  Future<Map<String, dynamic>> create(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/products/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> detail(int id) => _api.get('/products/$id/');
  Future<Map<String, dynamic>> update(int id, Map<String, dynamic> body, {required String idempotencyKey}) => _api.patch('/products/$id/', body, idempotencyKey: idempotencyKey);
}
