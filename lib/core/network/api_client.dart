import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/api_error.dart';

typedef HttpTransport = Future<http.Response> Function(http.Request request);

class ApiClient {
  ApiClient({required this.baseUrl, HttpTransport? transport})
      : _client = http.Client(),
        _transport = transport;

  final String baseUrl;
  final http.Client _client;
  final HttpTransport? _transport;
  String? _token;

  void setToken(String? token) => _token = token;

  Future<Map<String, dynamic>> get(String path) async {
    final request = http.Request('GET', Uri.parse('$baseUrl$path'));
    final response = await _send(request);
    return _decode(response);
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {String? idempotencyKey}) async {
    final request = http.Request('POST', Uri.parse('$baseUrl$path'))
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(body);
    if (idempotencyKey != null) request.headers['Idempotency-Key'] = idempotencyKey;
    final response = await _send(request);
    return _decode(response);
  }

  Future<http.Response> _send(http.Request request) {
    if (_token != null) request.headers['Authorization'] = 'Token $_token';
    if (_transport != null) return _transport!(request);
    return _client.send(request).then(http.Response.fromStream);
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiError.fromStatus(response.statusCode);
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const ApiError(kind: ApiErrorKind.unknown, message: 'Unexpected API response');
  }

}
