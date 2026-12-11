import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:path/path.dart' as p;

void main() {
  group('SettingsService', () {
    late AppDatabase database;
    late SettingsService service;
    late LoggingService logging;

    setUp(() async {
      database = AppDatabase.forTesting();
      service = SettingsService(database);
      logging = LoggingService();
      await logging.initialize();
    });

    tearDown(() async {
      await database.close();
      await logging.dispose();
    });

    test('loadAll returns defaults when database is empty', () async {
      final Result<AppSettings, LumeError> result = await service.loadAll();
      expect(result.isSuccess, isTrue);
      final settings = result.valueOrNull!;
      expect(settings.defaultSpeed, equals(1.0));
      expect(settings.hwdec, equals('auto-safe'));
      expect(settings.volume, equals(100));
      expect(settings.volumeMax, equals(600));
      expect(settings.seekStepS, equals(10));
      expect(settings.resume, equals('ask'));
      expect(settings.subsEnabled, isTrue);
      expect(settings.subsPreferredLangs, equals(['en']));
      expect(settings.subsAutoLoadSidecar, isTrue);
      expect(settings.audioPreferredLangs, equals(['en']));
      expect(settings.musicGapless, isTrue);
      expect(settings.musicReplayGain, equals('album'));
      expect(settings.eqEnabled, isFalse);
      expect(settings.eqPreset, equals('Flat'));
      expect(settings.eqBands, equals([0, 0, 0, 0, 0, 0, 0, 0, 0, 0]));
      expect(settings.eqPreamp, equals(0.0));
      expect(settings.miniPlayerBounds, isNull);
      expect(settings.openSubtitlesUsername, isNull);
    });

    test('setDefaultSpeed persists and loads correctly', () async {
      var result = await service.setDefaultSpeed(1.5);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.defaultSpeed, equals(1.5));
    });

    test('setHwdec persists and loads correctly', () async {
      var result = await service.setHwdec('vaapi');
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.hwdec, equals('vaapi'));
    });

    test('setVolume persists and loads correctly', () async {
      var result = await service.setVolume(75);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.volume, equals(75));
    });

    test('setVolumeMax persists and loads correctly', () async {
      var result = await service.setVolumeMax(500);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.volumeMax, equals(500));
    });

    test('setSeekStepS persists and loads correctly', () async {
      var result = await service.setSeekStepS(30);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.seekStepS, equals(30));
    });

    test('setResume validates and persists correctly', () async {
      // Valid values.
      for (final value in ['ask', 'always', 'never']) {
        var result = await service.setResume(value);
        expect(result.isSuccess, isTrue);
        final Result<AppSettings, LumeError> loadResult = await service
            .loadAll();
        expect(loadResult.valueOrNull!.resume, equals(value));
      }

      // Invalid value should fail.
      final Result<void, LumeError> invalidResult = await service.setResume(
        'invalid',
      );
      expect(invalidResult.isFailure, isTrue);
      expect(
        invalidResult.errorOrNull!.code,
        equals(LumeErrorCode.invalidSetting),
      );
    });

    test('setSubsEnabled persists and loads correctly', () async {
      var result = await service.setSubsEnabled(false);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.subsEnabled, isFalse);
    });

    test('setSubsPreferredLangs persists and loads correctly', () async {
      var result = await service.setSubsPreferredLangs(['en', 'es', 'fr']);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(
        loadResult.valueOrNull!.subsPreferredLangs,
        equals(['en', 'es', 'fr']),
      );
    });

    test('setSubsStyle persists and loads correctly', () async {
      const customStyle = SubtitleStyleSetting(
        size: 32,
        color: '#FF0000',
        border: 3.0,
        bg: '#00000080',
        pos: 80,
      );
      var result = await service.setSubsStyle(customStyle);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.subsStyle.size, equals(32));
      expect(loadResult.valueOrNull!.subsStyle.color, equals('#FF0000'));
      expect(loadResult.valueOrNull!.subsStyle.border, equals(3.0));
      expect(loadResult.valueOrNull!.subsStyle.bg, equals('#00000080'));
      expect(loadResult.valueOrNull!.subsStyle.pos, equals(80));
    });

    test('setSubsAutoLoadSidecar persists and loads correctly', () async {
      var result = await service.setSubsAutoLoadSidecar(false);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.subsAutoLoadSidecar, isFalse);
    });

    test('setAudioPreferredLangs persists and loads correctly', () async {
      var result = await service.setAudioPreferredLangs(['ja', 'en']);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.audioPreferredLangs, equals(['ja', 'en']));
    });

    test('setMusicGapless persists and loads correctly', () async {
      var result = await service.setMusicGapless(false);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.musicGapless, isFalse);
    });

    test('setMusicReplayGain validates and persists correctly', () async {
      // Valid values.
      for (final value in ['off', 'track', 'album']) {
        var result = await service.setMusicReplayGain(value);
        expect(result.isSuccess, isTrue);
        final Result<AppSettings, LumeError> loadResult = await service
            .loadAll();
        expect(loadResult.valueOrNull!.musicReplayGain, equals(value));
      }

      // Invalid value should fail.
      final Result<void, LumeError> invalidResult = await service
          .setMusicReplayGain('invalid');
      expect(invalidResult.isFailure, isTrue);
      expect(
        invalidResult.errorOrNull!.code,
        equals(LumeErrorCode.invalidSetting),
      );
    });

    test('setEqEnabled persists and loads correctly', () async {
      var result = await service.setEqEnabled(true);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.eqEnabled, isTrue);
    });

    test('setEqPreset persists and loads correctly', () async {
      var result = await service.setEqPreset('Rock');
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.eqPreset, equals('Rock'));
    });

    test('setEqBands validates and persists correctly', () async {
      // Valid: 10 bands.
      var result = await service.setEqBands(List.filled(10, 3.0));
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.eqBands, equals(List.filled(10, 3.0)));

      // Invalid: not 10 bands.
      final Result<void, LumeError> invalidResult = await service.setEqBands([
        1.0,
        2.0,
      ]);
      expect(invalidResult.isFailure, isTrue);
      expect(
        invalidResult.errorOrNull!.code,
        equals(LumeErrorCode.invalidSetting),
      );
    });

    test('setEqPreamp persists and loads correctly', () async {
      var result = await service.setEqPreamp(-5.0);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.eqPreamp, equals(-5.0));
    });

    test('setMiniPlayerBounds persists and loads correctly', () async {
      const bounds = MiniPlayerBounds(
        x: 100.0,
        y: 200.0,
        width: 400.0,
        height: 300.0,
      );
      var result = await service.setMiniPlayerBounds(bounds);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.miniPlayerBounds, equals(bounds));

      // Setting to null should remove it.
      result = await service.setMiniPlayerBounds(null);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult2 = await service
          .loadAll();
      expect(loadResult2.isSuccess, isTrue);
      expect(loadResult2.valueOrNull!.miniPlayerBounds, isNull);
    });

    test('setOpenSubtitlesUsername persists and loads correctly', () async {
      var result = await service.setOpenSubtitlesUsername('testuser');
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult = await service.loadAll();
      expect(loadResult.isSuccess, isTrue);
      expect(loadResult.valueOrNull!.openSubtitlesUsername, equals('testuser'));

      // Setting to null should remove it.
      result = await service.setOpenSubtitlesUsername(null);
      expect(result.isSuccess, isTrue);

      final Result<AppSettings, LumeError> loadResult2 = await service
          .loadAll();
      expect(loadResult2.isSuccess, isTrue);
      expect(loadResult2.valueOrNull!.openSubtitlesUsername, isNull);
    });

    test('settings round-trip: modify all settings and reload', () async {
      // Modify all settings.
      await service.setDefaultSpeed(1.25);
      await service.setHwdec('vaapi');
      await service.setVolume(80);
      await service.setVolumeMax(500);
      await service.setSeekStepS(5);
      await service.setResume('always');
      await service.setSubsEnabled(false);
      await service.setSubsPreferredLangs(['fr', 'de']);
      await service.setSubsStyle(
        const SubtitleStyleSetting(
          size: 28,
          color: '#00FF00',
          border: 1.5,
          bg: '#000000CC',
          pos: 90,
        ),
      );
      await service.setSubsAutoLoadSidecar(false);
      await service.setAudioPreferredLangs(['ko']);
      await service.setMusicGapless(false);
      await service.setMusicReplayGain('track');
      await service.setEqEnabled(true);
      await service.setEqPreset('Jazz');
      await service.setEqBands(List.generate(10, (i) => i.toDouble()));
      await service.setEqPreamp(2.5);
      await service.setMiniPlayerBounds(
        const MiniPlayerBounds(x: 50.0, y: 50.0, width: 320.0, height: 180.0),
      );
      await service.setOpenSubtitlesUsername('myuser');

      // Reload all and verify.
      final Result<AppSettings, LumeError> result = await service.loadAll();
      expect(result.isSuccess, isTrue);

      final settings = result.valueOrNull!;
      expect(settings.defaultSpeed, equals(1.25));
      expect(settings.hwdec, equals('vaapi'));
      expect(settings.volume, equals(80));
      expect(settings.volumeMax, equals(500));
      expect(settings.seekStepS, equals(5));
      expect(settings.resume, equals('always'));
      expect(settings.subsEnabled, isFalse);
      expect(settings.subsPreferredLangs, equals(['fr', 'de']));
      expect(settings.subsStyle.size, equals(28));
      expect(settings.subsStyle.color, equals('#00FF00'));
      expect(settings.subsStyle.border, equals(1.5));
      expect(settings.subsStyle.bg, equals('#000000CC'));
      expect(settings.subsStyle.pos, equals(90));
      expect(settings.subsAutoLoadSidecar, isFalse);
      expect(settings.audioPreferredLangs, equals(['ko']));
      expect(settings.musicGapless, isFalse);
      expect(settings.musicReplayGain, equals('track'));
      expect(settings.eqEnabled, isTrue);
      expect(settings.eqPreset, equals('Jazz'));
      expect(settings.eqBands, equals(List.generate(10, (i) => i.toDouble())));
      expect(settings.eqPreamp, equals(2.5));
      expect(
        settings.miniPlayerBounds,
        equals(
          const MiniPlayerBounds(x: 50.0, y: 50.0, width: 320.0, height: 180.0),
        ),
      );
      expect(settings.openSubtitlesUsername, equals('myuser'));
    });

    test('settings persist across database reopen (file-backed)', () async {
      // Use system temp directory (no platform channel needed).
      final tempDir = Directory.systemTemp;
      final dbFile = File(
        p.join(
          tempDir.path,
          'lume_test_persist_${DateTime.now().millisecondsSinceEpoch}.db',
        ),
      );
      if (await dbFile.exists()) await dbFile.delete();

      var db = AppDatabase.forFile(dbFile);
      var svc = SettingsService(db);

      // Set some values.
      await svc.setVolume(42);
      await svc.setHwdec('videotoolbox');
      await db.close();

      // Reopen the same file.
      db = AppDatabase.forFile(dbFile);
      svc = SettingsService(db);

      // Verify values persisted.
      final Result<AppSettings, LumeError> result = await svc.loadAll();
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.volume, equals(42));
      expect(result.valueOrNull!.hwdec, equals('videotoolbox'));

      await db.close();
      await dbFile.delete();
    });
  });

  group('AppSettingsController', () {
    late AppDatabase database;
    late ProviderContainer container;

    setUp(() async {
      database = AppDatabase.forTesting();
      container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
      );
    });

    tearDown(() async {
      container.dispose();
      await database.close();
    });

    test('loads defaults on first build', () async {
      final controller = container.read(appSettingsControllerProvider.notifier);
      final state = await controller.build();
      expect(state.defaultSpeed, equals(1.0));
      expect(state.volume, equals(100));
    });

    test('setVolume updates state reactively', () async {
      final controller = container.read(appSettingsControllerProvider.notifier);
      await controller.build(); // Initial load.

      final Result<void, LumeError> result = await controller.setVolume(75);
      expect(result.isSuccess, isTrue);

      final state = container.read(appSettingsControllerProvider).value;
      expect(state?.volume, equals(75));
    });

    test('setResume validates through controller', () async {
      final controller = container.read(appSettingsControllerProvider.notifier);
      await controller.build();

      var result = await controller.setResume('always');
      expect(result.isSuccess, isTrue);

      result = await controller.setResume('invalid');
      expect(result.isFailure, isTrue);
    });

    test('setEqBands validates through controller', () async {
      final controller = container.read(appSettingsControllerProvider.notifier);
      await controller.build();

      var result = await controller.setEqBands(List.filled(10, 1.0));
      expect(result.isSuccess, isTrue);

      result = await controller.setEqBands([1.0, 2.0]);
      expect(result.isFailure, isTrue);
    });

    test('setMusicReplayGain validates through controller', () async {
      final controller = container.read(appSettingsControllerProvider.notifier);
      await controller.build();

      var result = await controller.setMusicReplayGain('track');
      expect(result.isSuccess, isTrue);

      result = await controller.setMusicReplayGain('bad');
      expect(result.isFailure, isTrue);
    });
  });

  group('LoggingService', () {
    test('initialize and basic logging', () async {
      final logging = LoggingService();
      final Result<void, LumeError> result = await logging.initialize();
      // In test environment, getApplicationSupportDirectory may fail.
      // We just verify the service doesn't crash and handles errors gracefully.
      if (result.isFailure) {
        expect(result.errorOrNull!.code, equals(LumeErrorCode.database));
      } else {
        expect(result.isSuccess, isTrue);
        await logging.info('test', 'info message');
        await logging.debug('test', 'debug message');
        await logging.warning('test', 'warning message');
        await logging.error('test', 'error message', error: 'test error');
      }
      await logging.dispose();
    });
  });
}
