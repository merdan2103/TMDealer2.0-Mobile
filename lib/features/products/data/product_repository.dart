import '../../../core/network/api_client.dart';

class ProductRepository {
  const ProductRepository(this._api);
  final ApiClient _api;
  Future<List<Map<String, dynamic>>> list({bool sourceProducts = false}) => _api.getList(sourceProducts ? '/products/?source_products=1' : '/products/');
  Future<Map<String, dynamic>> create(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/products/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> detail(int id) => _api.get('/products/$id/');
  Future<Map<String, dynamic>> update(int id, Map<String, dynamic> body, {required String idempotencyKey}) => _api.patch('/products/$id/', body, idempotencyKey: idempotencyKey);
}
