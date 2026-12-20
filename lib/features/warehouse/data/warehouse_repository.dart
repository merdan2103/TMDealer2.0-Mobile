import '../../../core/network/api_client.dart';

class WarehouseRepository {
  const WarehouseRepository(this._api);
  final ApiClient _api;
  Future<Map<String, dynamic>> summary({String language = 'ru'}) => _api.get('/warehouse/?lang=$language');
  Future<Map<String, dynamic>> stock({int? productId, int? organizationId}) => _api.get('/packaging/stock/?product_id=${productId ?? ''}&organization_id=${organizationId ?? ''}');
}
