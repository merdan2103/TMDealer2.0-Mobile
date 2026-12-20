import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

abstract interface class QrInputAdapter {
  Future<String?> scanCamera(BuildContext context);
  Future<String?> pickImageFile();
}

class DeviceQrInputAdapter implements QrInputAdapter {
  DeviceQrInputAdapter({ImagePicker? picker, MobileScannerController? scanner})
      : _picker = picker ?? ImagePicker(),
        _scanner = scanner ?? MobileScannerController();

  final ImagePicker _picker;
  final MobileScannerController _scanner;

  @override
  Future<String?> scanCamera(BuildContext context) => Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => QrCameraPage(controller: _scanner)));

  @override
  Future<String?> pickImageFile() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return null;
    final capture = await _scanner.analyzeImage(file.path);
    if (capture == null) return null;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  void dispose() => _scanner.dispose();
}

class QrCameraPage extends StatelessWidget {
  const QrCameraPage({super.key, required this.controller});
  final MobileScannerController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('QR')),
        body: MobileScanner(
          controller: controller,
          onDetect: (capture) {
            for (final barcode in capture.barcodes) {
              final value = barcode.rawValue;
              if (value != null && value.isNotEmpty) {
                Navigator.of(context).pop(value);
                return;
              }
            }
          },
        ),
      );
}

class QrScanState {
  const QrScanState({this.token, this.result, this.isLoading = false, this.error});
  final String? token;
  final Map<String, dynamic>? result;
  final bool isLoading;
  final Object? error;
}
