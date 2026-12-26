import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quish_engine/quish_engine.dart';

/// User allow/deny lists; empty until M3-05 wires persistence.
final userListsProvider = Provider<UserLists>((ref) => UserLists.empty);

/// Runs [QuishEngine] against pasted, scanned, or shared input.
class CheckController extends Notifier<CheckReport?> {
  @override
  CheckReport? build() => null;

  /// Analyzes [input] using the current [userListsProvider] and stores the result.
  CheckReport check(String input) {
    final lists = ref.read(userListsProvider);
    final report = QuishEngine(lists: lists).analyze(input);
    state = report;
    return report;
  }
}

final checkControllerProvider = NotifierProvider<CheckController, CheckReport?>(
  CheckController.new,
);
