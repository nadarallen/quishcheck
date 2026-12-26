import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Persisted link/QR check history.
@TableIndex(
  name: 'idx_checks_created_at_ms',
  columns: {IndexedColumn(#createdAtMs, orderBy: OrderingMode.desc)},
)
@TableIndex(name: 'idx_checks_display_target', columns: {#displayTarget})
class Checks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get createdAtMs => integer().named('created_at_ms')();
  TextColumn get source => text()();
  TextColumn get rawInput => text()
      .named('raw_input')
      .check(rawInput.length.isSmallerOrEqualValue(4096))();
  TextColumn get payloadKind => text().named('payload_kind')();
  TextColumn get displayTarget => text().named('display_target').nullable()();
  IntColumn get score => integer()();
  TextColumn get verdict => text()();
  TextColumn get findingsJson => text().named('findings_json')();
  TextColumn get engineVersion => text().named('engine_version')();
  TextColumn get rulesetVersion => text().named('ruleset_version')();
  TextColumn get expansionJson => text().named('expansion_json').nullable()();
}

/// User allow/deny list entries.
class ListEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()();
  TextColumn get value => text()();
  IntColumn get createdAtMs => integer().named('created_at_ms')();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {kind, value},
  ];
}

/// Key-value app settings.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [Checks, ListEntries, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'quishcheck',
      native: DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }
}
