import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quish_engine/quish_engine.dart';

import '../data/providers.dart';
import '../data/repositories/history_repository.dart';
import '../features/history/history_page.dart';
import '../features/home/home_page.dart';
import '../features/input/picker/qr_picker_page.dart';
import '../features/input/scan/scan_page.dart';
import '../features/lists/lists_page.dart';
import '../features/privacy/privacy_page.dart';
import '../features/settings/settings_page.dart';
import '../features/verdict/verdict_page.dart';

/// Provides the single [GoRouter] instance for the app and disposes it.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomePage()),
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryPage(),
      ),
      GoRoute(path: '/lists', builder: (context, state) => const ListsPage()),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/privacy',
        builder: (context, state) => const PrivacyPage(),
      ),
      GoRoute(path: '/scan', builder: (context, state) => const ScanPage()),
      GoRoute(
        path: '/picker',
        redirect: (context, state) =>
            state.extra is QrPickerRouteArgs ? null : '/',
        builder: (context, state) {
          final args = state.extra! as QrPickerRouteArgs;
          return QrPickerPage(candidates: args.candidates);
        },
      ),
      GoRoute(
        path: '/verdict',
        redirect: (context, state) =>
            state.extra is VerdictRouteArgs || state.extra is CheckReport
            ? null
            : '/',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is VerdictRouteArgs) {
            return VerdictPage(
              report: extra.report,
              source: extra.source,
              truncated: extra.truncated,
            );
          }
          return VerdictPage(report: extra! as CheckReport);
        },
      ),
      GoRoute(
        path: '/verdict/:historyId',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['historyId'] ?? '');
          if (id == null) {
            return const _HistoryNotFoundPage();
          }
          return _HistoryVerdictLoader(historyId: id);
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _HistoryVerdictLoader extends ConsumerWidget {
  const _HistoryVerdictLoader({required this.historyId});

  final int historyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<HistoryEntry?>(
      future: ref.read(historyRepositoryProvider).byId(historyId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final entry = snapshot.data;
        if (entry == null) {
          return const _HistoryNotFoundPage();
        }
        return VerdictPage(
          report: entry.report,
          source: entry.source,
          saveToHistory: false,
        );
      },
    );
  }
}

class _HistoryNotFoundPage extends StatelessWidget {
  const _HistoryNotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Not found')),
      body: const Center(child: Text('History entry not found.')),
    );
  }
}
