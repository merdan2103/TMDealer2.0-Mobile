import 'dart:async';

enum ApiErrorKind { network, timeout, unauthorized, forbidden, notFound, validation, conflict, rateLimited, unavailable, unknown }

class ApiError implements Exception {
  const ApiError({required this.kind, required this.message, this.statusCode, this.retryAfter, this.fieldErrors = const {}});

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;
  final int? retryAfter;
  final Map<String, String> fieldErrors;

  factory ApiError.fromStatus(int statusCode, {String? message, int? retryAfter}) => ApiError(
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
        message: message ?? 'API request failed',
      );

  factory ApiError.fromTransport(Object error) => ApiError(
        kind: error is TimeoutException ? ApiErrorKind.timeout : ApiErrorKind.network,
        message: error.toString(),
      );

  @override
  String toString() => 'ApiError($kind, $statusCode)';
}
