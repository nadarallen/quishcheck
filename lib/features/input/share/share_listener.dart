import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../l10n/messages.dart';
import '../../../platform/share_channel.dart';
import '../../check/check_controller.dart';
import '../../verdict/verdict_page.dart';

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
    _subscription = channel.shares.listen(_handlePayload);
    final initial = await channel.getInitialShare();
    if (initial != null && mounted) {
      await _handlePayload(initial);
    }
  }

  Future<void> _handlePayload(SharePayload payload) async {
    switch (payload) {
      case ShareText(:final text, :final truncated):
        final gen = ++_generation;
        final report = await ref
            .read(checkControllerProvider.notifier)
            .check(text);
        if (!mounted || gen != _generation) {
          return;
        }
        final router = ref.read(routerProvider);
        router.go('/');
        router.push(
          '/verdict',
          extra: VerdictRouteArgs(
            report: report,
            source: 'share_text',
            truncated: truncated,
          ),
        );
      case ShareError(:final code):
        final id = switch (code) {
          ShareErrorCode.tooLarge => AppMessages.eShareTooLarge,
          ShareErrorCode.unsupportedMime => AppMessages.eShareUnsupportedMime,
          ShareErrorCode.unreadable => AppMessages.eShareUnreadable,
        };
        widget.scaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(AppMessages.textFor(id))),
        );
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
