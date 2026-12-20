import '../data/qr_repository.dart';
import '../domain/qr_input.dart';

class QrScanController {
  QrScanController(QrRepository repository) : _repository = repository;
  final QrRepository _repository;
  int _generation = 0;
  QrScanState state = const QrScanState();

  Future<void> lookup(String token) async {
    final generation = ++_generation;
    state = QrScanState(token: token, isLoading: true);
    try {
      final result = await _repository.lookup(token);
      if (generation != _generation) return;
      state = QrScanState(token: token, result: result);
    } catch (error) {
      if (generation != _generation) return;
      state = QrScanState(token: token, error: error);
    }
  }

  void clear() {
    _generation++;
    state = const QrScanState();
  }
}
