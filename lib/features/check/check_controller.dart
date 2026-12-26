import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quish_engine/quish_engine.dart';

import '../../data/providers.dart';

/// Streams the persisted allow/deny lists from [listsRepositoryProvider].
final userListsStreamProvider = StreamProvider<UserLists>((ref) {
  return ref.watch(listsRepositoryProvider).watch();
});

/// Current allow/deny lists, falling back to [UserLists.empty] while loading.
final userListsProvider = Provider<UserLists>((ref) {
  return ref.watch(userListsStreamProvider).value ?? UserLists.empty;
});

/// Runs [QuishEngine] against pasted, scanned, or shared input.
class CheckController extends Notifier<CheckReport?> {
  @override
  CheckReport? build() => null;

  /// Analyzes [input] using the stored [UserLists] and stores the result.
  ///
  /// Waits for [userListsStreamProvider] if the lists are still loading so a
  /// check never runs against empty lists.
  Future<CheckReport> check(String input) async {
    final lists = await ref.read(listsRepositoryProvider).watch().first;
    final report = QuishEngine(lists: lists).analyze(input);
    state = report;
    return report;
  }
}

final checkControllerProvider = NotifierProvider<CheckController, CheckReport?>(
  CheckController.new,
);
