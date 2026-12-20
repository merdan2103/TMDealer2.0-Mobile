import 'package:flutter_test/flutter_test.dart';
import 'package:tmdealer_mobile/core/errors/api_error.dart';

void main() {
  test('maps API status to typed error kind', () {
    expect(ApiError.fromStatus(409).kind, ApiErrorKind.conflict);
    expect(ApiError.fromStatus(429).kind, ApiErrorKind.rateLimited);
    expect(ApiError.fromStatus(503).kind, ApiErrorKind.unavailable);
  });
}
