import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../l10n/messages.dart';
import '../../../platform/qr_decoder.dart';
import '../../check/check_controller.dart';
import '../../verdict/verdict_page.dart';
import '../picker/qr_picker_page.dart';

enum _ScanStage { loading, rationale, scanning, error }

/// Camera QR scanner with one-time rationale and offline-only decoding.
class ScanPage extends ConsumerStatefulWidget {
  const ScanPage({super.key});

  @override
  ConsumerState<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends ConsumerState<ScanPage>
    with WidgetsBindingObserver {
  static const int _maxInputLength = 4096;

  _ScanStage _stage = _ScanStage.loading;
  QrDecoderErrorKind? _errorKind;
  bool _checkFailed = false;
  bool _handlingDetection = false;
  bool _cameraStarted = false;
  bool _startPending = false;
  bool _stopAfterStart = false;
  StreamSubscription<List<String>>? _subscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_initFlow);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_stage != _ScanStage.scanning || _handlingDetection) {
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (_startPending) {
        _stopAfterStart = true;
      } else {
        _stopCamera();
      }
    } else if (state == AppLifecycleState.inactive) {
      if (!_startPending) {
        _stopCamera();
      }
    } else if (state == AppLifecycleState.resumed) {
      _stopAfterStart = false;
      if (!_startPending && !_cameraStarted) {
        _startScanner();
      }
    }
  }

  Future<void> _initFlow() async {
    final seen = await ref
        .read(settingsRepositoryProvider)
        .getCameraRationaleSeen();
    if (!mounted) {
      return;
    }
    if (!seen) {
      setState(() {
        _stage = _ScanStage.rationale;
      });
      return;
    }
    await _startScanner();
  }

  Future<void> _acceptRationale() async {
    await ref.read(settingsRepositoryProvider).setCameraRationaleSeen(true);
    if (!mounted) {
      return;
    }
    await _startScanner();
  }

  Future<void> _startScanner() async {
    if (_startPending || _handlingDetection) {
      return;
    }
    _startPending = true;
    _stopAfterStart = false;
    final decoder = ref.read(qrDecoderProvider);
    _subscription ??= decoder.detectionBatches.listen(
      _onDetectionBatch,
      onError: _onStreamError,
    );
    setState(() {
      _stage = _ScanStage.scanning;
      _errorKind = null;
      _checkFailed = false;
    });
    try {
      await decoder.start();
      _startPending = false;
      if (!mounted || _handlingDetection) {
        await decoder.stop();
        return;
      }
      _cameraStarted = true;
      if (_stopAfterStart) {
        _stopAfterStart = false;
        await _stopCamera();
      }
    } on QrDecoderException catch (e) {
      _startPending = false;
      _stopAfterStart = false;
      if (!mounted || _handlingDetection) {
        return;
      }
      _cameraStarted = false;
      setState(() {
        _stage = _ScanStage.error;
        _errorKind = e.kind;
      });
    } on Object {
      _startPending = false;
      _stopAfterStart = false;
      if (!mounted || _handlingDetection) {
        return;
      }
      _cameraStarted = false;
      setState(() {
        _stage = _ScanStage.error;
        _errorKind = QrDecoderErrorKind.cameraUnavailable;
      });
    }
  }

  Future<void> _stopCamera() async {
    if (!_cameraStarted) {
      return;
    }
    _cameraStarted = false;
    await ref.read(qrDecoderProvider).stop();
  }

  void _onStreamError(Object error, StackTrace stackTrace) {
    if (!mounted || _handlingDetection) {
      return;
    }
    _cameraStarted = false;
    final kind = error is QrDecoderException
        ? error.kind
        : QrDecoderErrorKind.cameraUnavailable;
    setState(() {
      _stage = _ScanStage.error;
      _errorKind = kind;
    });
  }

  Future<void> _onDetectionBatch(List<String> rawBatch) async {
    if (_handlingDetection || !mounted) {
      return;
    }
    final codes = dedupeQrCandidates(rawBatch);
    if (codes.isEmpty) {
      return;
    }
    _handlingDetection = true;
    await _stopCamera();
    if (!mounted) {
      return;
    }

    final String? chosen;
    if (codes.length == 1) {
      chosen = codes.first;
    } else {
      chosen = await context.push<String>(
        '/picker',
        extra: QrPickerRouteArgs(candidates: codes),
      );
      if (chosen == null) {
        _handlingDetection = false;
        if (mounted) {
          await _startScanner();
        }
        return;
      }
    }

    final truncated = chosen.length > _maxInputLength
        ? chosen.substring(0, _maxInputLength)
        : chosen;

    try {
      final report = await ref
          .read(checkControllerProvider.notifier)
          .check(truncated);
      if (!mounted) {
        return;
      }
      context.pushReplacement(
        '/verdict',
        extra: VerdictRouteArgs(report: report, source: 'scan'),
      );
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _handlingDetection = false;
        _stage = _ScanStage.error;
        _checkFailed = true;
      });
    }
  }

  void _goToPaste() {
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR')),
      body: SafeArea(
        child: switch (_stage) {
          _ScanStage.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          _ScanStage.rationale => _RationaleView(
            onContinue: _acceptRationale,
            onNotNow: () => context.pop(),
          ),
          _ScanStage.scanning => _ScannerView(
            preview: ref
                .read(qrDecoderProvider)
                .buildPreview(key: const ValueKey('qr_preview')),
          ),
          _ScanStage.error => _ErrorView(
            errorKind: _errorKind,
            checkFailed: _checkFailed,
            onTryAgain: _startScanner,
            onPasteInstead: _goToPaste,
          ),
        },
      ),
    );
  }
}

class _RationaleView extends StatelessWidget {
  const _RationaleView({required this.onContinue, required this.onNotNow});

  final VoidCallback onContinue;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.qr_code_scanner,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text('Camera access', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(
                'quishcheck uses your camera only to read QR codes. '
                'The picture stays on your phone and nothing is stored.',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onContinue,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Continue'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onNotNow,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Not now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerView extends StatelessWidget {
  const _ScannerView({required this.preview});

  final Widget preview;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(label: 'QR code camera preview', child: preview),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.black54,
            child: const Text(
              'Point the camera at a QR code',
              style: TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.errorKind,
    required this.checkFailed,
    required this.onTryAgain,
    required this.onPasteInstead,
  });

  final QrDecoderErrorKind? errorKind;
  final bool checkFailed;
  final VoidCallback onTryAgain;
  final VoidCallback onPasteInstead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDenied = errorKind == QrDecoderErrorKind.permissionDenied;
    final title = checkFailed
        ? 'Could not check QR code'
        : isDenied
        ? 'Camera permission needed'
        : 'Camera unavailable';
    final body = checkFailed
        ? 'Something went wrong while checking that QR code.'
        : isDenied
        ? AppMessages.textFor(AppMessages.eCameraDenied)
        : 'Camera is not available on this device.';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.no_photography,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(body, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onPasteInstead,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Paste instead'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onTryAgain,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
