enum ApiErrorKind { unauthorized, forbidden, validation, conflict, rateLimited, unavailable, unknown }

class ApiError implements Exception {
  const ApiError({required this.kind, required this.message, this.statusCode, this.fieldErrors = const {}});

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  factory ApiError.fromStatus(int statusCode, {String? message}) => ApiError(
        kind: switch (statusCode) {
          401 => ApiErrorKind.unauthorized,
          403 => ApiErrorKind.forbidden,
          400 || 422 => ApiErrorKind.validation,
          409 => ApiErrorKind.conflict,
          429 => ApiErrorKind.rateLimited,
          >= 500 => ApiErrorKind.unavailable,
          _ => ApiErrorKind.unknown,
        },
        statusCode: statusCode,
        message: message ?? 'API request failed',
      );

  @override
  String toString() => 'ApiError($kind, $statusCode)';
}
