import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../errors/api_error.dart';

typedef HttpTransport = Future<http.Response> Function(http.Request request);

class ApiClient {
  ApiClient({required this.baseUrl, HttpTransport? transport, this.timeout = const Duration(seconds: 20)})
      : _client = http.Client(),
        _transport = transport;

  final String baseUrl;
  final http.Client _client;
  final HttpTransport? _transport;
  final Duration timeout;
  String? _token;

  void setToken(String? token) => _token = token;

  Future<Map<String, dynamic>> get(String path) async {
    final request = http.Request('GET', Uri.parse('$baseUrl$path'));
    return _decode(await _send(request));
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {String? idempotencyKey}) async {
    final request = http.Request('POST', Uri.parse('$baseUrl$path'))
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(body);
    if (idempotencyKey != null) request.headers['Idempotency-Key'] = idempotencyKey;
    return _decode(await _send(request));
  }

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body, {String? idempotencyKey}) async {
    final request = http.Request('PATCH', Uri.parse('$baseUrl$path'))
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(body);
    if (idempotencyKey != null) request.headers['Idempotency-Key'] = idempotencyKey;
    return _decode(await _send(request));
  }

  Future<http.Response> _send(http.Request request) {
    if (_token != null) request.headers['Authorization'] = 'Token $_token';
    final future = _transport != null ? _transport!(request) : _client.send(request).then(http.Response.fromStream);
    return future.timeout(timeout).catchError((Object error) {
      if (error is ApiError) throw error;
      if (error is TimeoutException || error is SocketException || error is http.ClientException) {
        throw ApiError.fromTransport(error);
      }
      throw error;
    });
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      Map<String, dynamic>? payload;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) payload = decoded;
      } catch (_) {
        // Keep the typed HTTP error when the server returns a non-JSON body.
      }
      final bodyRetryAfter = (payload?['retry_after'] as num?)?.toInt();
      final headerRetryAfter = int.tryParse(response.headers['retry-after'] ?? '');
      throw ApiError.fromStatus(
        response.statusCode,
        message: payload?['error'] as String? ?? payload?['detail'] as String?,
        retryAfter: bodyRetryAfter ?? headerRetryAfter,
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const ApiError(kind: ApiErrorKind.unknown, message: 'Unexpected API response');
  }

}
