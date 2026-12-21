enum QrTokenError { empty, invalidFormat, wrongSite }

class QrTokenException implements Exception {
  const QrTokenException(this.code);
  final QrTokenError code;

  @override
  String toString() => 'QrTokenException($code)';
}

final _tokenPattern = RegExp(r'^[A-Za-z0-9_-]+$');

/// Converts both the raw token and the public QR URL printed by the web app
/// into the token expected by the authenticated API endpoints.
///
/// Web uses `/api/qr/verify/<token>/` for unit QR codes and
/// `/api/packaging/verify/<token>/` for package QR codes. Query parameters and
/// fragments are intentionally ignored, just like the browser URL parser.
String normalizeQrToken(String raw, {String? expectedOrigin}) {
  final value = raw.trim();
  if (value.isEmpty) throw const QrTokenException(QrTokenError.empty);
  if (_tokenPattern.hasMatch(value)) return value;

  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme.isEmpty || uri.host.isEmpty) {
    throw const QrTokenException(QrTokenError.invalidFormat);
  }
  if (expectedOrigin != null && uri.origin != expectedOrigin) {
    throw const QrTokenException(QrTokenError.wrongSite);
  }

  final parts = uri.pathSegments.where((part) => part.isNotEmpty).toList(growable: false);
  final validPath = parts.length == 4 &&
      parts[0] == 'api' &&
      (parts[1] == 'qr' || parts[1] == 'packaging') &&
      parts[2] == 'verify';
  if (!validPath || !_tokenPattern.hasMatch(parts[3])) {
    throw const QrTokenException(QrTokenError.invalidFormat);
  }
  return parts[3];
}
