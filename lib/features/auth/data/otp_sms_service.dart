import 'package:flutter/services.dart';

class OtpSmsService {
  static const _channel = MethodChannel('tmdealer.otp_sms');

  static String? extractCode(String message) {
    final match = RegExp(r'(?<!\d)\d{6}(?!\d)').firstMatch(message);
    return match?.group(0);
  }

  void listen(void Function(String code) onCode) {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'otpCode') return;
      final message = call.arguments as String? ?? '';
      final code = extractCode(message);
      if (code != null) onCode(code);
    });
  }

  Future<void> startUserConsent() async {
    try {
      await _channel.invokeMethod<void>('startUserConsent');
    } on MissingPluginException {
      // Manual entry remains available on unsupported platforms/builds.
    } on PlatformException {
      // User denial, timeout, or missing Play Services must not block manual entry.
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stopSmsListener');
    } on MissingPluginException {
      // No native listener on unsupported platforms.
    } on PlatformException {
      // Listener cleanup is best effort; the Flutter field remains usable.
    }
    _channel.setMethodCallHandler(null);
  }
}
