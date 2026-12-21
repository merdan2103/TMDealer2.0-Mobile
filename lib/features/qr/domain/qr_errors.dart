enum QrInputError { cameraPermission, cameraUnavailable, imageUnreadable, noCode }

class QrInputException implements Exception {
  const QrInputException(this.code, [this.cause]);
  final QrInputError code;
  final Object? cause;
}
