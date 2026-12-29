import 'dart:async';

enum ApiErrorKind { network, timeout, unauthorized, forbidden, notFound, validation, conflict, rateLimited, unavailable, unknown }

class ApiError implements Exception {
  const ApiError({
    required this.kind,
    required this.message,
    this.statusCode,
    this.retryAfter,
    this.endpoint,
    this.responseBody,
    this.fieldErrors = const {},
  });

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;
  final int? retryAfter;
  final String? endpoint;
  final String? responseBody;
  final Map<String, String> fieldErrors;

  factory ApiError.fromStatus(int statusCode, {String? message, int? retryAfter, String? endpoint, String? responseBody}) => ApiError(
        kind: switch (statusCode) {
          401 => ApiErrorKind.unauthorized,
          403 => ApiErrorKind.forbidden,
          404 => ApiErrorKind.notFound,
          400 || 422 => ApiErrorKind.validation,
          409 => ApiErrorKind.conflict,
          429 => ApiErrorKind.rateLimited,
          >= 500 => ApiErrorKind.unavailable,
          _ => ApiErrorKind.unknown,
        },
        statusCode: statusCode,
        retryAfter: retryAfter,
        endpoint: endpoint,
        responseBody: responseBody,
        message: message ?? 'API request failed',
      );

  factory ApiError.fromTransport(Object error, {String? endpoint}) => ApiError(
        kind: error is TimeoutException ? ApiErrorKind.timeout : ApiErrorKind.network,
        message: error is TimeoutException ? 'Request timed out' : 'Network request failed',
        endpoint: endpoint,
      );

  @override
  String toString() => 'ApiError($kind, $statusCode, $endpoint)';
}
