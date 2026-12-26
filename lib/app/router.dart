import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quish_engine/quish_engine.dart';

import '../features/home/home_page.dart';
import '../features/verdict/verdict_page.dart';

/// Provides the single [GoRouter] instance for the app and disposes it.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomePage()),
      GoRoute(
        path: '/verdict',
        redirect: (context, state) => state.extra is CheckReport ? null : '/',
        builder: (context, state) {
          final report = state.extra! as CheckReport;
          return VerdictPage(report: report);
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
