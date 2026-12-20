import '../../../core/network/api_client.dart';

class PackagingRepository {
  const PackagingRepository(this._api);
  final ApiClient _api;
  Future<List<Map<String, dynamic>>> types() => _api.getList('/packaging/types/');
  Future<List<Map<String, dynamic>>> instances() => _api.getList('/packaging/instances/');
  Future<Map<String, dynamic>> groups({String language = 'ru'}) => _api.get('/packaging/groups/?lang=${Uri.encodeQueryComponent(language)}');
  Future<Map<String, dynamic>> create(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/packaging/instances/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> open(int id, {required String idempotencyKey}) => _api.post('/packaging/instances/$id/open/', const {}, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> aggregate(int id, Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/packaging/instances/$id/aggregate/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> split(int id, Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/packaging/instances/$id/split/', body, idempotencyKey: idempotencyKey);
  Future<Map<String, dynamic>> repack(Map<String, dynamic> body, {required String idempotencyKey}) => _api.post('/packaging/repack/', body, idempotencyKey: idempotencyKey);
  Future<List<int>> qrImage(String token) => _api.getBytes('/packaging/qr/${Uri.encodeComponent(token)}/');
}
