import '../../../core/network/api_client.dart';

class OrganizationRepository {
  const OrganizationRepository(this._api);
  final ApiClient _api;

  Future<List<Map<String, dynamic>>> catalog() async {
    final response = await _api.get('/organizations/catalog/');
    final value = response['results'];
    return value is List ? value.whereType<Map<String, dynamic>>().toList(growable: false) : const [];
  }
}
