import '../../../core/network/api_client.dart';

class HistoryRepository {
  const HistoryRepository(this._api);
  final ApiClient _api;
  Future<Map<String, dynamic>> list({required String from, required String to}) {
    final query = Uri(queryParameters: {'from': from, 'to': to}).query;
    return _api.get('/history/?$query');
  }
}
