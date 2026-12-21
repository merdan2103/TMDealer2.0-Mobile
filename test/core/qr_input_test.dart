import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:tmdealer_mobile/features/qr/domain/qr_errors.dart';
import 'package:tmdealer_mobile/features/qr/domain/qr_input.dart';

class _FakePicker implements QrImagePicker {
  _FakePicker(this.file);
  final XFile file;
  @override
  Future<XFile?> pickImage() async => file;
}

class _FakeDecoder implements QrImageDecoder {
  _FakeDecoder(this.values);
  final List<String> values;
  String? path;
  bool pathExistedWhenDecoded = false;
  @override
  Future<List<String>> decode(String localPath) async {
    path = localPath;
    pathExistedWhenDecoded = await File(localPath).exists();
    return values;
  }
}

void main() {
  test('image decoder receives a real local path and returns the QR token', () async {
    final directory = await Directory.systemTemp.createTemp('tmdealer_qr_test_');
    addTearDown(() => directory.delete(recursive: true));
    final path = '${directory.path}/qr.png';
    await File(path).writeAsBytes(base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ));
    final decoder = _FakeDecoder(['group-token']);
    final adapter = DeviceQrInputAdapter(
      picker: _FakePicker(XFile(path)),
      imageDecoder: decoder,
    );

    expect(await adapter.pickImageFile(), 'group-token');
    expect(decoder.path, isNot(path));
    expect(decoder.path, endsWith('.png'));
    expect(decoder.pathExistedWhenDecoded, isTrue);
  });

  test('content URI is copied to a temporary local file before decoding', () async {
    final decoder = _FakeDecoder(['item-token']);
    final adapter = DeviceQrInputAdapter(
      picker: _FakePicker(XFile.fromData(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
        path: 'content://gallery/qr',
      )),
      imageDecoder: decoder,
    );

    expect(await adapter.pickImageFile(), 'item-token');
    expect(decoder.path, isNotNull);
    expect(decoder.path, isNot(startsWith('content://')));
  });

  test('unreadable QR image reports a user-visible no-code error', () async {
    final adapter = DeviceQrInputAdapter(
      picker: _FakePicker(XFile.fromData(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
        path: 'content://gallery/no-qr',
      )),
      imageDecoder: _FakeDecoder(const []),
    );

    expect(
      adapter.pickImageFile(),
      throwsA(isA<QrInputException>().having((error) => error.code, 'code', QrInputError.noCode)),
    );
  });

  test('permission denial is normalized for the retry UI', () {
    final error = cameraInputError(const MobileScannerException(errorCode: MobileScannerErrorCode.permissionDenied));
    expect(error.code, QrInputError.cameraPermission);
  });

  testWidgets('scanner route opens and can be reopened after leaving it', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: QrCameraPage(controller: MobileScannerController(autoStart: false)),
    ));
    expect(find.byType(QrCameraPage), findsOneWidget);
    await tester.pumpWidget(MaterialApp(
      home: QrCameraPage(controller: MobileScannerController(autoStart: false)),
    ));
    expect(find.byType(QrCameraPage), findsOneWidget);
  });

  test('camera detections use the first non-empty code and ignore duplicates', () {
    expect(firstQrToken([null, '', 'package-token', 'second-token']), 'package-token');
  });

  test('decoded public verification URL is normalized before the caller sees it', () async {
    final adapter = DeviceQrInputAdapter(
      picker: _FakePicker(XFile.fromData(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
        path: 'content://gallery/qr-url',
      )),
      imageDecoder: _FakeDecoder(['https://tmdealer.nstruebel.com/api/qr/verify/abc-123/?source=qr']),
    );

    expect(await adapter.pickImageFile(), 'abc-123');
  });
}
