import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../auth/presentation/auth_text.dart';
import 'qr_errors.dart';

abstract interface class QrInputAdapter {
  Future<String?> scanCamera(BuildContext context);
  Future<String?> pickImageFile();
}

abstract interface class QrImagePicker {
  Future<XFile?> pickImage();
}

class DeviceQrImagePicker implements QrImagePicker {
  DeviceQrImagePicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<XFile?> pickImage() => _picker.pickImage(source: ImageSource.gallery);
}

abstract interface class QrImageDecoder {
  Future<List<String>> decode(String localPath);
}

String? firstQrToken(Iterable<String?> values) {
  for (final value in values) {
    if (value != null && value.isNotEmpty) return value;
  }
  return null;
}

QrInputException cameraInputError(Object error) {
  if (error is MobileScannerException &&
      error.errorCode == MobileScannerErrorCode.permissionDenied) {
    return const QrInputException(QrInputError.cameraPermission);
  }
  return QrInputException(QrInputError.cameraUnavailable, error);
}

class MobileScannerImageDecoder implements QrImageDecoder {
  const MobileScannerImageDecoder(this.controller);
  final MobileScannerController controller;

  @override
  Future<List<String>> decode(String localPath) async {
    final capture = await controller.analyzeImage(localPath);
    return capture?.barcodes
            .map((barcode) => barcode.rawValue)
            .whereType<String>()
            .where((value) => value.isNotEmpty)
            .toList(growable: false) ??
        const <String>[];
  }
}

class DeviceQrInputAdapter implements QrInputAdapter {
  DeviceQrInputAdapter({
    QrImagePicker? picker,
    MobileScannerController? scanner,
    QrImageDecoder? imageDecoder,
  })  : _picker = picker ?? DeviceQrImagePicker(),
        _scanner = scanner ?? MobileScannerController(autoStart: false) {
    _imageDecoder = imageDecoder ?? MobileScannerImageDecoder(_scanner);
  }

  final QrImagePicker _picker;
  final MobileScannerController _scanner;
  late final QrImageDecoder _imageDecoder;

  @override
  Future<String?> scanCamera(BuildContext context) {
    // A route owns its controller. A fresh controller makes permission retry
    // and reopening deterministic after the previous route was closed.
    final controller = MobileScannerController(autoStart: false);
    return Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => QrCameraPage(controller: controller)),
    );
  }

  @override
  Future<String?> pickImageFile() async {
    final selected = await _picker.pickImage();
    if (selected == null) return null;

    Directory? temporaryDirectory;
    try {
      final resolved = await _resolveLocalImage(selected);
      temporaryDirectory = resolved.temporaryDirectory;
      final values = await _imageDecoder.decode(resolved.path);
      if (values.isEmpty) throw const QrInputException(QrInputError.noCode);
      // Camera and gallery return the same token to the caller, which uses
      // the same lookup/card flow. QR contents are never logged.
      return values.first;
    } on QrInputException {
      rethrow;
    } catch (error) {
      throw QrInputException(QrInputError.imageUnreadable, error);
    } finally {
      if (temporaryDirectory != null) {
        try {
          await temporaryDirectory.delete(recursive: true);
        } catch (_) {
          // Cleanup must not replace the useful scan result/error.
        }
      }
    }
  }

  Future<_ResolvedQrImage> _resolveLocalImage(XFile selected) async {
    final selectedPath = selected.path;
    if (selectedPath.isNotEmpty &&
        !selectedPath.startsWith('content://') &&
        await File(selectedPath).exists()) {
      return _ResolvedQrImage(selectedPath);
    }

    // Android providers can return content://. analyzeImage requires a real
    // filesystem path, so copy the XFile into an app-owned temporary file.
    final directory = await Directory.systemTemp.createTemp('tmdealer_qr_');
    final extension = _extension(selectedPath, selected.mimeType);
    final path = '${directory.path}/selected$extension';
    await File(path).writeAsBytes(await selected.readAsBytes(), flush: true);
    return _ResolvedQrImage(path, temporaryDirectory: directory);
  }

  String _extension(String path, String? mimeType) {
    final uriPath = Uri.tryParse(path)?.path ?? path;
    final dot = uriPath.lastIndexOf('.');
    if (dot >= 0 && dot < uriPath.length - 1) {
      final candidate = uriPath.substring(dot);
      if (candidate.length <= 5) return candidate;
    }
    if (mimeType == 'image/png') return '.png';
    if (mimeType == 'image/webp') return '.webp';
    return '.jpg';
  }

  Future<void> dispose() => _scanner.dispose();
}

class _ResolvedQrImage {
  const _ResolvedQrImage(this.path, {this.temporaryDirectory});
  final String path;
  final Directory? temporaryDirectory;
}

class QrCameraPage extends StatefulWidget {
  const QrCameraPage({super.key, required this.controller});
  final MobileScannerController controller;

  @override
  State<QrCameraPage> createState() => _QrCameraPageState();
}

class _QrCameraPageState extends State<QrCameraPage>
    with WidgetsBindingObserver {
  late MobileScannerController _controller = widget.controller;
  bool _starting = false;
  bool _handled = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startCamera());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || _handled) return;
    switch (state) {
      case AppLifecycleState.resumed:
        _startCamera();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // Permission dialogs can cause inactive before initialization.
        if (_controller.value.isInitialized) unawaited(_controller.stop());
    }
  }

  Future<void> _startCamera() async {
    if (!mounted || _handled || _starting) return;
    _starting = true;
    if (mounted) setState(() => _error = null);
    try {
      await _controller.start();
      if (!mounted) return;
      final error = _controller.value.error;
      if (error != null) setState(() => _error = _cameraError(error));
    } catch (error) {
      if (mounted) setState(() => _error = _cameraError(error));
    } finally {
      _starting = false;
    }
  }

  Object _cameraError(Object error) {
    return cameraInputError(error);
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final value = firstQrToken([barcode.rawValue]);
      if (value == null) continue;
      _handled = true;
      unawaited(_controller.stop());
      if (mounted) Navigator.of(context).pop(value);
      return;
    }
  }

  Future<void> _retryPermission() async {
    await _controller.stop();
    await _controller.dispose();
    if (!mounted) return;
    setState(() {
      _controller = MobileScannerController(autoStart: false);
      _error = null;
    });
    await _startCamera();
  }

  String _errorText(BuildContext context, Object error) {
    if (error is QrInputException) {
      switch (error.code) {
        case QrInputError.cameraPermission:
          return AuthText.value(context, 'cameraPermission');
        case QrInputError.cameraUnavailable:
          return AuthText.value(context, 'cameraUnavailable');
        case QrInputError.imageUnreadable:
          return AuthText.value(context, 'imageUnreadable');
        case QrInputError.noCode:
          return AuthText.value(context, 'qrNoCode');
      }
    }
    return AuthText.value(context, 'cameraUnavailable');
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(AuthText.value(context, 'scan'))),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            key: ValueKey(_controller),
            controller: _controller,
            onDetect: _onDetect,
            placeholderBuilder: (context, child) => const ColoredBox(
              color: Colors.black,
              child: Center(child: CircularProgressIndicator()),
            ),
            errorBuilder: (context, scannerError, child) => ColoredBox(
              color: Colors.black,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _errorText(context, scannerError),
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          if (error != null)
            Center(
              child: Card(
                margin: const EdgeInsets.all(24),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_errorText(context, error), textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _retryPermission,
                        child: Text(AuthText.value(context, 'retry')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_closeController());
    super.dispose();
  }

  Future<void> _closeController() async {
    await _controller.stop();
    await _controller.dispose();
  }
}

class QrScanState {
  const QrScanState({this.token, this.result, this.isLoading = false, this.error});
  final String? token;
  final Map<String, dynamic>? result;
  final bool isLoading;
  final Object? error;
}
