import 'dart:convert';

import 'package:lume/data/db/database.dart';
import 'package:lume/services/settings_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'output_delay_store.g.dart';

/// Settings key: `{ "<output id>": { "label": "...", "delayMs": 150 } }`.
const outputDelaysKey = 'audio.deviceDelays';

/// The audio delay saved for each output (P2-05b), in the settings table.
class OutputDelayStore {
  OutputDelayStore(this._db);

  final AppDatabase _db;

  Future<Map<String, ({String label, int delayMs})>> all() async {
    try {
      final raw = await _db.settingsDao.getRawValue(outputDelaysKey);
      if (raw == null) return {};
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return {};
      return {
        for (final MapEntry(:key, :value) in map.entries)
          if (value is Map<String, dynamic> && value['delayMs'] is int)
            key: (
              label: (value['label'] as String?) ?? key,
              delayMs: value['delayMs'] as int,
            ),
      };
    } on Object {
      return {};
    }
  }

  /// The delay saved for output [id], or 0.
  Future<int> delayFor(String id) async => (await all())[id]?.delayMs ?? 0;

  /// Saves [delayMs] for output [id]; 0 removes the entry.
  Future<void> save(String id, String label, int delayMs) async {
    final entries = await all();
    if (delayMs == 0) {
      entries.remove(id);
    } else {
      entries[id] = (label: label, delayMs: delayMs);
    }
    await _db.settingsDao.upsertRaw(
      outputDelaysKey,
      jsonEncode({
        for (final MapEntry(:key, :value) in entries.entries)
          key: {'label': value.label, 'delayMs': value.delayMs},
      }),
    );
  }
}

@Riverpod(keepAlive: true)
OutputDelayStore outputDelayStore(Ref ref) =>
    OutputDelayStore(ref.watch(appDatabaseProvider));
