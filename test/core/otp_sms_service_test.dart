import 'package:flutter_test/flutter_test.dart';

import 'package:tmdealer_mobile/features/auth/data/otp_sms_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('extracts a standalone six-digit OTP from SMS User Consent text', () {
    expect(OtpSmsService.extractCode('Код: 123456. Действителен 5 мин.'), '123456');
    expect(OtpSmsService.extractCode('Code: 123456\n@tmdealer.nstruebel.com #123456'), '123456');
  });

  test('does not extract part of a longer number and keeps manual fallback safe', () {
    expect(OtpSmsService.extractCode('reference 1234567'), isNull);
    expect(OtpSmsService.extractCode('no code here'), isNull);
  });

  test('keeps manual entry available when the native SMS channel is unavailable', () async {
    final service = OtpSmsService();
    await service.startUserConsent();
    await service.stop();
  });
}
