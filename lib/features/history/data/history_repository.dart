import '../../../core/network/api_client.dart';

class HistoryRepository {
  const HistoryRepository(this._api);
  final ApiClient _api;
  Future<Map<String, dynamic>> list({String? from, String? to}) {
    final values = <String, String>{
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
    };
    final query = Uri(queryParameters: values).query;
    return _api.get(query.isEmpty ? '/history/' : '/history/?$query');
  }
}
