// T-051 fake camera platform for mobile_scanner. No main: shared test helper.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class FakeScanner extends MobileScannerPlatform {
  final _codes = StreamController<BarcodeCapture?>.broadcast();
  int starts = 0;
  bool running = false;

  /// null: the camera starts. 'denied': permission denied. Other: a camera error.
  String? error;

  /// start() waits while this is set.
  Completer<void>? startGate;

  void scan(String raw) => _codes.add(BarcodeCapture(barcodes: [Barcode(rawValue: raw)]));

  @override
  Stream<BarcodeCapture?> get barcodesStream => _codes.stream;
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Widget buildCameraView() => const SizedBox.expand();
  @override
  Future<void> updateScanWindow(Rect? window) async {}

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async {
    starts++;
    await startGate?.future;
    if (error != null) {
      throw MobileScannerException(
        errorCode: error == 'denied' ? MobileScannerErrorCode.permissionDenied : MobileScannerErrorCode.genericError,
      );
    }
    running = true;
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.unavailable,
      size: Size(480, 640),
    );
  }

  @override
  Future<void> stop() async => running = false;
  @override
  Future<void> dispose() async => running = false;
}
