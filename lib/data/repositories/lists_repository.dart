import 'package:drift/drift.dart';
import 'package:quish_engine/quish_engine.dart';

import '../db/app_database.dart';

/// Kind of user list entry.
enum ListKind { allow, deny }

/// Persisted allow/deny list operations.
class ListsRepository {
  ListsRepository(this._db);

  final AppDatabase _db;

  /// Adds [value] to [kind], removing it from the opposite list atomically.
  ///
  /// [value] is expected to be already normalised. Adding the same value twice
  /// is a no-op.
  Future<void> add(ListKind kind, String value, {int? createdAtMs}) {
    final opposite = kind == ListKind.allow ? ListKind.deny : ListKind.allow;
    final timestamp = createdAtMs ?? 0;

    return _db.transaction(() async {
      await (_db.delete(
            _db.listEntries,
          )..where((t) => t.kind.equals(opposite.name) & t.value.equals(value)))
          .go();

      await _db
          .into(_db.listEntries)
          .insert(
            ListEntriesCompanion.insert(
              kind: kind.name,
              value: value,
              createdAtMs: timestamp,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  /// Removes [value] from [kind].
  Future<int> remove(ListKind kind, String value) {
    return (_db.delete(
      _db.listEntries,
    )..where((t) => t.kind.equals(kind.name) & t.value.equals(value))).go();
  }

  /// Watches all allow and deny entries as a [UserLists].
  Stream<UserLists> watch() {
    final query = _db.select(_db.listEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAtMs, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ]);

    return query.watch().map((rows) {
      final allow = <String>{};
      final deny = <String>{};
      for (final row in rows) {
        if (row.kind == ListKind.allow.name) {
          allow.add(row.value);
        } else if (row.kind == ListKind.deny.name) {
          deny.add(row.value);
        }
      }
      return UserLists(allow: allow, deny: deny);
    });
  }
}
