import '../../../core/network/api_client.dart';

class HistoryRepository {
  const HistoryRepository(this._api);
  final ApiClient _api;
  Future<Map<String, dynamic>> list({required String from, required String to}) => _api.get('/history/?from=$from&to=$to');
}
