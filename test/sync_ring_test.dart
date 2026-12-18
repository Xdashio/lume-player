import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/presentation/panel/subtitle_sync_page.dart';
import 'package:lume/services/sync_service.dart';

/// The sync ring fills while Quick sync reads the sound, stays full while
/// it matches and spins otherwise (docs/07 — Sync to audio).
void main() {
  test('fills with the read progress during a quick sync', () {
    expect(
      syncRingValue(
        SyncMode.quick,
        const SyncProgress(SyncStage.reading, fraction: 0.4),
      ),
      0.4,
    );
  });

  test('stays full while matching', () {
    expect(
      syncRingValue(SyncMode.quick, const SyncProgress(SyncStage.matching)),
      1,
    );
  });

  test('spins while the length is unknown or before reading', () {
    expect(
      syncRingValue(SyncMode.quick, const SyncProgress(SyncStage.reading)),
      isNull,
    );
    expect(
      syncRingValue(SyncMode.quick, const SyncProgress(SyncStage.preparing)),
      isNull,
    );
    expect(syncRingValue(SyncMode.quick, null), isNull);
  });

  test('spins during a deep sync', () {
    expect(
      syncRingValue(
        SyncMode.deep,
        const SyncProgress(SyncStage.reading, fraction: 0.4),
      ),
      isNull,
    );
  });
}
