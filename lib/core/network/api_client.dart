import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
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
  Future<void> Function()? onUnauthorized;

  bool get hasToken => _token?.isNotEmpty == true;

  void setToken(String? token) => _token = token;

  void setUnauthorizedHandler(Future<void> Function()? handler) => onUnauthorized = handler;

  Future<Map<String, dynamic>> get(String path) async {
    final request = http.Request('GET', Uri.parse('$baseUrl$path'));
    return _decodeMap(await _send(request), endpoint: _safeEndpoint(request.url));
  }

  Future<List<Map<String, dynamic>>> getList(String path) async {
    final request = http.Request('GET', Uri.parse('$baseUrl$path'));
    final endpoint = _safeEndpoint(request.url);
    final decoded = await _decodeJson(await _send(request), endpoint: endpoint);
    if (decoded is List) return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
    throw ApiError(kind: ApiErrorKind.unknown, message: 'Expected a JSON list', endpoint: endpoint);
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {String? idempotencyKey}) async {
    final request = http.Request('POST', Uri.parse('$baseUrl$path'))
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(body);
    if (idempotencyKey != null) request.headers['Idempotency-Key'] = idempotencyKey;
    return _decodeMap(await _send(request), endpoint: _safeEndpoint(request.url));
  }

  Future<List<Map<String, dynamic>>> postList(String path, Map<String, dynamic> body, {String? idempotencyKey}) async {
    final request = http.Request('POST', Uri.parse('$baseUrl$path'))
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(body);
    if (idempotencyKey != null) request.headers['Idempotency-Key'] = idempotencyKey;
    final endpoint = _safeEndpoint(request.url);
    final decoded = await _decodeJson(await _send(request), endpoint: endpoint);
    if (decoded is List) return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
    throw ApiError(kind: ApiErrorKind.unknown, message: 'Expected a JSON list', endpoint: endpoint);
  }

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body, {String? idempotencyKey}) async {
    final request = http.Request('PATCH', Uri.parse('$baseUrl$path'))
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(body);
    if (idempotencyKey != null) request.headers['Idempotency-Key'] = idempotencyKey;
    return _decodeMap(await _send(request), endpoint: _safeEndpoint(request.url));
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final request = http.Request('DELETE', Uri.parse('$baseUrl$path'));
    return _decodeMap(await _send(request), endpoint: _safeEndpoint(request.url));
  }

  Future<List<int>> getBytes(String path) async {
    final request = http.Request('GET', Uri.parse('$baseUrl$path'));
    final response = await _send(request);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiError.fromStatus(response.statusCode, endpoint: _safeEndpoint(request.url));
    }
    return response.bodyBytes;
  }

  Future<http.Response> _send(http.Request request) async {
    if (_token != null) request.headers['Authorization'] = 'Token $_token';
    request.headers['X-TMDealer-Client'] = 'TMDealer Android';
    request.headers['X-TMDealer-Platform'] = 'Android';
    final qrDiagnostic = _isQrRequest(request.url);
    if (qrDiagnostic && kDebugMode) {
      debugPrint('[QR API] ${request.method} ${request.url}');
    }
    try {
      final future = _transport != null ? _transport(request) : _client.send(request).then(http.Response.fromStream);
      final response = await future.timeout(timeout);
      if (qrDiagnostic && kDebugMode) {
        debugPrint('[QR API] response status=${response.statusCode} body=${response.body}');
      }
      return response;
    } on ApiError catch (error) {
      throw _normalizeTransportApiError(error, endpoint: _safeEndpoint(request.url));
    } catch (error) {
      throw _transportError(error, endpoint: _safeEndpoint(request.url));
    }
  }

  ApiError _transportError(Object error, {required String endpoint}) {
    if (error is TimeoutException) {
      return ApiError.fromTransport(error, endpoint: endpoint);
    }
    if (error is SocketException ||
        error is http.ClientException ||
        error is HttpException ||
        error is HandshakeException ||
        error is OSError ||
        _isConnectionFailure(error)) {
      return ApiError.fromTransport(error, endpoint: endpoint);
    }
    return ApiError(
      kind: ApiErrorKind.network,
      message: 'Network request failed (${error.runtimeType})',
      endpoint: endpoint,
    );
  }

  ApiError _normalizeTransportApiError(ApiError error, {required String endpoint}) {
    if (error.statusCode != null ||
        (error.kind != ApiErrorKind.unknown && error.kind != ApiErrorKind.network && error.kind != ApiErrorKind.timeout)) {
      return error;
    }
    return ApiError(
      kind: error.kind == ApiErrorKind.timeout ? ApiErrorKind.timeout : ApiErrorKind.network,
      message: error.kind == ApiErrorKind.timeout ? 'Request timed out' : 'Network request failed',
      endpoint: error.endpoint ?? endpoint,
    );
  }

  bool _isConnectionFailure(Object error) {
    final value = error.toString().toLowerCase();
    return value.contains('connection reset') ||
        value.contains('connection closed') ||
        value.contains('connection aborted') ||
        value.contains('broken pipe') ||
        value.contains('socket closed');
  }

  Map<String, dynamic> _decodeMap(http.Response response, {required String endpoint}) {
    final decoded = _decodeJson(response, endpoint: endpoint);
    if (decoded is Map<String, dynamic>) return decoded;
    throw ApiError(kind: ApiErrorKind.unknown, message: 'Expected a JSON object', endpoint: endpoint);
  }

  dynamic _decodeJson(http.Response response, {required String endpoint}) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = _errorMessage(response.body);
      final retryAfter = _retryAfter(response);
      final error = ApiError.fromStatus(
        response.statusCode,
        message: message,
        retryAfter: retryAfter,
        endpoint: endpoint,
        responseBody: response.body,
      );
      if (error.kind == ApiErrorKind.unauthorized && hasToken) {
        final handler = onUnauthorized;
        if (handler != null) Future<void>.microtask(handler);
      }
      throw error;
    }
    if (response.statusCode == 204 || response.body.trim().isEmpty) return const <String, dynamic>{};
    final decoded = jsonDecode(response.body);
    return decoded;
  }

  bool _isQrRequest(Uri uri) => uri.path.contains('/qr/lookup/') ||
      uri.path.contains('/qr/verify/') ||
      uri.path.contains('/packaging/verify/') ||
      uri.path.contains('/sales/scan/');

  String? _errorMessage(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        for (final key in const ['error', 'detail', 'message']) {
          final value = decoded[key];
          if (value is String && value.trim().isNotEmpty) return value.trim();
        }
      }
    } catch (_) {
      // Keep the typed status error when a server returns non-JSON text.
    }
    return null;
  }

  int? _retryAfter(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final value = decoded['retry_after'];
        if (value is num) return value.toInt();
      }
    } catch (_) {
      // A non-JSON error body can still provide Retry-After in the header.
    }
    return int.tryParse(response.headers['retry-after'] ?? '');
  }

  String _safeEndpoint(Uri? uri) {
    if (uri == null) return 'unknown';
    final path = uri.path.replaceFirstMapped(
      RegExp(r'(/(?:qr/(?:lookup|verify)|sales/scan|packaging/(?:qr|verify))/)[^/]+'),
      (match) => '${match.group(1)}<redacted>',
    );
    return path;
  }

}
