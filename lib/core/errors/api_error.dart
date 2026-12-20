import 'dart:async';

enum ApiErrorKind { network, timeout, unauthorized, forbidden, notFound, validation, conflict, rateLimited, unavailable, unknown }

class ApiError implements Exception {
  const ApiError({required this.kind, required this.message, this.statusCode, this.endpoint, this.fieldErrors = const {}});

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;
  final String? endpoint;
  final Map<String, String> fieldErrors;

  factory ApiError.fromStatus(int statusCode, {String? message, String? endpoint}) => ApiError(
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
        endpoint: endpoint,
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
