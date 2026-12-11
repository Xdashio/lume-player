import 'package:drift/drift.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/db/tables.dart';

part 'settings_dao.g.dart';

/// Data access for the `settings` table.
@DriftAccessor(tables: [Settings])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.attachedDatabase);

  Future<String?> getRawValue(String key) async {
    final row = await (select(
      settings,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<Map<String, String>> getAllRaw() async {
    final rows = await select(settings).get();
    return {for (final row in rows) row.key: row.value};
  }

  Future<void> upsertRaw(String key, String jsonValue) {
    return into(settings).insertOnConflictUpdate(
      SettingsCompanion.insert(key: key, value: jsonValue),
    );
  }

  Future<int> deleteKey(String key) {
    return (delete(settings)..where((t) => t.key.equals(key))).go();
  }
}
