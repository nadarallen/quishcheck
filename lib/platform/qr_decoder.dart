import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// App-owned error categories for QR camera scanning.
enum QrDecoderErrorKind { permissionDenied, cameraUnavailable }

/// App-owned exception thrown by [QrDecoder] when the camera cannot be used.
class QrDecoderException implements Exception {
  const QrDecoderException(this.kind);

  final QrDecoderErrorKind kind;
}

/// Platform abstraction for live QR scanning and static image QR decoding.
abstract interface class QrDecoder {
  /// Stream of non-empty raw QR value batches detected in a single frame.
  Stream<List<String>> get detectionBatches;

  /// Decodes any QR codes found in the image at [path].
  Future<List<String>> analyzeImage(String path);

  /// Starts the camera preview and detection stream.
  Future<void> start();

  /// Stops the camera preview and detection stream.
  Future<void> stop();

  /// Releases camera resources.
  Future<void> dispose();

  /// Builds the camera preview widget.
  Widget buildPreview({Key? key});
}

/// [QrDecoder] backed by `mobile_scanner`.
class MobileScannerQrDecoder implements QrDecoder {
  MobileScannerQrDecoder({MobileScannerController? controller})
    : _controller =
          controller ??
          MobileScannerController(
            autoStart: false,
            facing: CameraFacing.back,
            formats: const [BarcodeFormat.qrCode],
            returnImage: false,
          );

  final MobileScannerController _controller;

  @override
  Stream<List<String>> get detectionBatches {
    return _controller.barcodes.transform(
      StreamTransformer<BarcodeCapture, List<String>>.fromHandlers(
        handleData: (capture, sink) {
          final values = [
            for (final barcode in capture.barcodes)
              if (barcode.rawValue != null && barcode.rawValue!.isNotEmpty)
                barcode.rawValue!,
          ];
          if (values.isNotEmpty) {
            sink.add(values);
          }
        },
        handleError: (error, stackTrace, sink) {
          sink.addError(_mapError(error), stackTrace);
        },
      ),
    );
  }

  @override
  Future<List<String>> analyzeImage(String path) async {
    final capture = await _controller.analyzeImage(
      path,
      formats: const [BarcodeFormat.qrCode],
    );
    if (capture == null) {
      return const [];
    }
    return [
      for (final barcode in capture.barcodes)
        if (barcode.rawValue != null && barcode.rawValue!.isNotEmpty)
          barcode.rawValue!,
    ];
  }

  @override
  Future<void> start() async {
    try {
      await _controller.start();
    } on MobileScannerException catch (e) {
      if (e.errorCode == MobileScannerErrorCode.controllerInitializing) {
        return;
      }
      throw _mapMobileScannerException(e);
    } on Object {
      throw const QrDecoderException(QrDecoderErrorKind.cameraUnavailable);
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _controller.stop();
    } on Object {
      // Ignore stop errors when the controller is already stopped or disposed.
    }
  }

  @override
  Future<void> dispose() => _controller.dispose();

  @override
  Widget buildPreview({Key? key}) {
    return MobileScanner(
      key: key,
      controller: _controller,
      useAppLifecycleState: false,
    );
  }

  static QrDecoderException _mapError(Object error) {
    if (error is MobileScannerException) {
      return _mapMobileScannerException(error);
    }
    return const QrDecoderException(QrDecoderErrorKind.cameraUnavailable);
  }

  static QrDecoderException _mapMobileScannerException(
    MobileScannerException error,
  ) {
    if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
      return const QrDecoderException(QrDecoderErrorKind.permissionDenied);
    }
    return const QrDecoderException(QrDecoderErrorKind.cameraUnavailable);
  }
}

/// Provides the [QrDecoder] for the scan screen and disposes it when unused.
final qrDecoderProvider = Provider.autoDispose<QrDecoder>((ref) {
  final decoder = MobileScannerQrDecoder();
  ref.onDispose(decoder.dispose);
  return decoder;
});
