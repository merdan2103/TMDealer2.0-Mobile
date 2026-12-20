import '../../../core/network/api_client.dart';

class QrRepository {
  const QrRepository(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> lookup(String token) => _api.get('/qr/lookup/${Uri.encodeComponent(token)}/');
  Future<Map<String, dynamic>> verifySale(String token) => _api.get('/sales/scan/${Uri.encodeComponent(token)}/');
}
