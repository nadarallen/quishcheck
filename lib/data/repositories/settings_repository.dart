import '../db/app_database.dart';

/// Keys and defaults for persisted app settings.
abstract final class SettingKeys {
  static const historyEnabled = 'history_enabled';
  static const retentionDays = 'retention_days';
  static const expansionEnabled = 'expansion_enabled';
  static const cameraRationaleSeen = 'camera_rationale_seen';
}

/// Allowed retention day values; 0 means keep forever.
const Set<int> allowedRetentionDays = {0, 7, 30, 90, 365};

/// Typed access to key-value settings with safe fallbacks.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const bool defaultHistoryEnabled = true;
  static const int defaultRetentionDays = 90;
  static const bool defaultExpansionEnabled = false;
  static const bool defaultCameraRationaleSeen = false;

  Future<bool> getHistoryEnabled() =>
      _getBool(SettingKeys.historyEnabled, defaultHistoryEnabled);

  Future<void> setHistoryEnabled(bool value) =>
      _set(SettingKeys.historyEnabled, value.toString());

  Future<int> getRetentionDays() async {
    final raw = await _getRaw(SettingKeys.retentionDays);
    if (raw == null) return defaultRetentionDays;
    final parsed = int.tryParse(raw);
    if (parsed == null || !allowedRetentionDays.contains(parsed)) {
      return defaultRetentionDays;
    }
    return parsed;
  }

  Future<void> setRetentionDays(int days) {
    final normalized = allowedRetentionDays.contains(days)
        ? days
        : defaultRetentionDays;
    return _set(SettingKeys.retentionDays, normalized.toString());
  }

  Future<bool> getExpansionEnabled() =>
      _getBool(SettingKeys.expansionEnabled, defaultExpansionEnabled);

  Future<void> setExpansionEnabled(bool value) =>
      _set(SettingKeys.expansionEnabled, value.toString());

  Future<bool> getCameraRationaleSeen() =>
      _getBool(SettingKeys.cameraRationaleSeen, defaultCameraRationaleSeen);

  Future<void> setCameraRationaleSeen(bool value) =>
      _set(SettingKeys.cameraRationaleSeen, value.toString());

  Future<bool> _getBool(String key, bool fallback) async {
    final raw = await _getRaw(key);
    if (raw == 'true') return true;
    if (raw == 'false') return false;
    return fallback;
  }

  Future<String?> _getRaw(String key) async {
    final row = await (_db.select(
      _db.settings,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> _set(String key, String value) async {
    await _db
        .into(_db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(key: key, value: value),
        );
  }
}
