import '../../../core/network/api_client.dart';

class ProductRepository {
  const ProductRepository(this._api);
  final ApiClient _api;
  Future<List<Map<String, dynamic>>> list({bool sourceProducts = false}) => _api.getList(sourceProducts ? '/products/?source_products=1' : '/products/');
  Future<Map<String, dynamic>> create(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/products/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> detail(int id) => _api.get('/products/$id/');
  Future<Map<String, dynamic>> update(int id, Map<String, dynamic> body, {required String idempotencyKey}) => _api.patch('/products/$id/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> delete(int id) => _api.delete('/products/$id/');
  Future<List<Map<String, dynamic>>> categories() => _api.getList('/categories/');
  Future<List<Map<String, dynamic>>> subcategories({int? categoryId}) => _api.getList(categoryId == null ? '/subcategories/' : '/subcategories/?category=$categoryId');
  Future<Map<String, dynamic>> createSubcategory(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/subcategories/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> barcodeLookup(String barcode) => _api.get('/products/barcode-lookup/?barcode=${Uri.encodeQueryComponent(barcode)}');
}
