import '../../../core/network/api_client.dart';

class WarehouseRepository {
  const WarehouseRepository(this._api);
  final ApiClient _api;
  Future<List<Map<String, dynamic>>> summary({String language = 'ru'}) => _api.getList('/warehouse/?lang=${Uri.encodeQueryComponent(language)}');
  Future<Map<String, dynamic>> stock({required int productId, required int organizationId}) => _api.get('/packaging/stock/?product_id=$productId&organization_id=$organizationId');
}
