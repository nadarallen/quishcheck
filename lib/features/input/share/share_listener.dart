import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../l10n/messages.dart';
import '../../../platform/qr_decoder.dart';
import '../../../platform/share_channel.dart';
import '../../check/check_controller.dart';
import '../../verdict/verdict_page.dart';
import '../picker/qr_picker_page.dart';

/// Listens for incoming Android shares and routes them to `/verdict`.
class ShareListener extends ConsumerStatefulWidget {
  const ShareListener({
    required this.scaffoldMessengerKey,
    required this.child,
    super.key,
  });

  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey;
  final Widget child;

  @override
  ConsumerState<ShareListener> createState() => _ShareListenerState();
}

class _ShareListenerState extends ConsumerState<ShareListener> {
  StreamSubscription<SharePayload>? _subscription;
  int _generation = 0;
  bool _streamDelivered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _startListening();
    });
  }

  Future<void> _startListening() async {
    final channel = ref.read(shareChannelProvider);
    _subscription = channel.shares.listen((payload) {
      _streamDelivered = true;
      _handlePayload(payload);
    });
    final initial = await channel.getInitialShare();
    if (initial != null && mounted && !_streamDelivered) {
      await _handlePayload(initial);
    }
  }

  Future<void> _handlePayload(SharePayload payload) async {
    switch (payload) {
      case ShareText(:final text, :final truncated):
        final gen = ++_generation;
        await _checkAndOpenVerdict(
          text,
          source: 'share_text',
          truncated: truncated,
          gen: gen,
        );
      case ShareImage(:final path):
        final gen = ++_generation;
        final channel = ref.read(shareChannelProvider);
        final List<String> rawCodes;
        try {
          rawCodes = await ref.read(qrDecoderProvider).analyzeImage(path);
        } catch (_) {
          if (mounted && gen == _generation) {
            _showSnackBar(AppMessages.eShareUnreadable);
          }
          return;
        } finally {
          unawaited(channel.discardFile(path));
        }
        if (!mounted || gen != _generation) {
          return;
        }
        final codes = dedupeQrCandidates(rawCodes);
        final router = ref.read(routerProvider);
        if (codes.isEmpty) {
          router.go('/');
          _showSnackBar(AppMessages.eNoQr);
          return;
        }
        final String? selected;
        if (codes.length == 1) {
          selected = codes.first;
        } else {
          router.go('/');
          selected = await router.push<String>(
            '/picker',
            extra: QrPickerRouteArgs(candidates: codes),
          );
        }
        if (selected == null || !mounted || gen != _generation) {
          return;
        }
        const maxLength = 4096;
        final truncated = selected.length > maxLength;
        final bounded = truncated ? selected.substring(0, maxLength) : selected;
        await _checkAndOpenVerdict(
          bounded,
          source: 'share_image',
          truncated: truncated,
          gen: gen,
        );
      case ShareError(:final code):
        final id = switch (code) {
          ShareErrorCode.tooLarge => AppMessages.eShareTooLarge,
          ShareErrorCode.unsupportedMime => AppMessages.eShareUnsupportedMime,
          ShareErrorCode.unreadable => AppMessages.eShareUnreadable,
        };
        _showSnackBar(id);
    }
  }

  Future<void> _checkAndOpenVerdict(
    String input, {
    required String source,
    required bool truncated,
    required int gen,
  }) async {
    try {
      final report = await ref
          .read(checkControllerProvider.notifier)
          .check(input);
      if (!mounted || gen != _generation) {
        return;
      }
      final router = ref.read(routerProvider);
      router.go('/');
      router.push(
        '/verdict',
        extra: VerdictRouteArgs(
          report: report,
          source: source,
          truncated: truncated,
        ),
      );
    } catch (_) {
      if (mounted && gen == _generation) {
        _showSnackBar(AppMessages.eShareCheckFailed);
      }
    }
  }

  void _showSnackBar(String messageId) {
    widget.scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(AppMessages.textFor(messageId))),
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
