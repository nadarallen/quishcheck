import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'data/providers.dart';
import 'features/input/share/share_listener.dart';

void main() {
  runApp(const ProviderScope(child: QuishCheckApp()));
}

/// Root widget for quishcheck.
class QuishCheckApp extends ConsumerStatefulWidget {
  const QuishCheckApp({super.key});

  @override
  ConsumerState<QuishCheckApp> createState() => _QuishCheckAppState();
}

class _QuishCheckAppState extends ConsumerState<QuishCheckApp> {
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _pruneHistoryOnStart();
  }

  Future<void> _pruneHistoryOnStart() async {
    try {
      final days = await ref
          .read(settingsRepositoryProvider)
          .getRetentionDays();
      if (days > 0) {
        await ref
            .read(historyRepositoryProvider)
            .pruneOlderThan(days, DateTime.now().millisecondsSinceEpoch);
      }
    } on Object {
      // Retention pruning must never block app startup.
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return ShareListener(
      scaffoldMessengerKey: _scaffoldMessengerKey,
      child: MaterialApp.router(
        title: 'quishcheck',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        scaffoldMessengerKey: _scaffoldMessengerKey,
        routerConfig: router,
        builder: (context, child) {
          final theme = Theme.of(context);
          final isDark = theme.brightness == Brightness.dark;
          final iconBrightness = isDark ? Brightness.light : Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: iconBrightness,
              systemNavigationBarColor: theme.colorScheme.surface,
              systemNavigationBarIconBrightness: iconBrightness,
              systemNavigationBarContrastEnforced: false,
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
