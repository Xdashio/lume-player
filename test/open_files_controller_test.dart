import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/open_files/data/file_picker.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

class FakePicker implements FilePicker {
  @override
  Future<String?> pickFolder() async => null;

  @override
  Future<String?> pickPlaylistFile({required String label}) async => null;

  @override
  Future<String?> savePlaylistFile({required String suggestedName}) async =>
      null;

  List<String> result = const [];
  Exception? error;
  String? lastLabel;
  String? lastKind;

  @override
  Future<List<String>> pickVideos({required String label}) async {
    lastLabel = label;
    lastKind = 'videos';
    if (error != null) throw error!;
    return result;
  }

  @override
  Future<List<String>> pickSubtitles({required String label}) async {
    lastLabel = label;
    lastKind = 'subtitles';
    if (error != null) throw error!;
    return result;
  }
}

void main() {
  late Directory dir;
  late FakeEngine engine;
  late FakePicker picker;
  late ProviderContainer container;

  String file(String name) {
    final f = File('${dir.path}/$name')..writeAsStringSync('x');
    return f.path;
  }

  OpenFilesController opener() =>
      container.read(openFilesControllerProvider.notifier);
  int opens() => container.read(openFilesControllerProvider);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lume_open_');
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    picker = FakePicker();
    // Build the player controller so it hears engine events.
    container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        filePickerProvider.overrideWithValue(picker),
      ],
    )..read(playerControllerProvider);
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
    dir.deleteSync(recursive: true);
  });

  group('openPaths', () {
    test('videos open as the playlist and count as an open', () async {
      final a = file('a.mkv');
      final b = file('b.MP4');
      final result = await opener().openPaths([a, b]);

      expect(
        result,
        const Result<OpenOutcome, LumeError>.success(OpenOutcome.video),
      );
      expect(calls(), ['open([[$a, $b], 0])']);
      expect(opens(), 1);
    });

    test('other files and missing files are skipped', () async {
      final video = file('film.webm');
      final notes = file('notes.txt');
      final result = await opener().openPaths([
        notes,
        '${dir.path}/gone.mkv',
        video,
      ]);

      expect(result.isSuccess, isTrue);
      expect(calls(), ['open([[$video], 0])']);
    });

    test('a folder is not a file', () async {
      final folder = Directory('${dir.path}/season.mkv')..createSync();
      final result = await opener().openPaths([folder.path]);

      expect(result.errorOrNull?.code, LumeErrorCode.fileNotFound);
      expect(calls(), isEmpty);
    });

    test('nothing that exists fails with fileNotFound', () async {
      final result = await opener().openPaths(['${dir.path}/gone.mkv']);

      expect(result.errorOrNull?.code, LumeErrorCode.fileNotFound);
      expect(calls(), isEmpty);
      expect(opens(), 0);
    });

    test('only unsupported files fail with unsupportedFormat', () async {
      final result = await opener().openPaths([file('notes.txt')]);

      expect(result.errorOrNull?.code, LumeErrorCode.unsupportedFormat);
      expect(calls(), isEmpty);
      expect(opens(), 0);
    });

    test('a subtitle loads onto a playing video', () async {
      engine.emit(const EngineEvent.duration(Duration(minutes: 20)));
      await Future<void>.delayed(Duration.zero);
      final srt = file('film.srt');

      final result = await opener().openPaths([srt]);

      expect(result.valueOrNull, OpenOutcome.subtitle);
      expect(calls(), ['command([[sub-add, $srt, select]])']);
      expect(opens(), 0, reason: 'the player is already showing');
    });

    test('a subtitle with no video playing is unsupported', () async {
      final result = await opener().openPaths([file('film.srt')]);

      expect(result.errorOrNull?.code, LumeErrorCode.unsupportedFormat);
      expect(calls(), isEmpty);
    });

    test('with videos in the drop, subtitles are left out', () async {
      engine.emit(const EngineEvent.duration(Duration(minutes: 20)));
      await Future<void>.delayed(Duration.zero);
      final video = file('film.mkv');

      await opener().openPaths([file('film.srt'), video]);

      expect(calls(), ['open([[$video], 0])']);
    });

    test('each open counts again', () async {
      final video = file('film.mkv');
      await opener().openPaths([video]);
      await opener().openPaths([video]);

      expect(opens(), 2);
    });
  });

  group('pickAndOpen', () {
    test('opens the pick with the filter label', () async {
      final video = file('film.mkv');
      picker.result = [video];

      final result = await opener().pickAndOpen(label: 'Videos');

      expect(picker.lastLabel, 'Videos');
      expect(result.valueOrNull, OpenOutcome.video);
      expect(calls(), ['open([[$video], 0])']);
    });

    test('cancel succeeds with nothing opened', () async {
      final result = await opener().pickAndOpen(label: 'Videos');

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(calls(), isEmpty);
      expect(opens(), 0);
    });

    test('a dialog error is a failure, not a throw', () async {
      picker.error = Exception('no portal');

      final result = await opener().pickAndOpen(label: 'Videos');

      expect(result.errorOrNull?.code, LumeErrorCode.unknown);
    });
  });

  test('player open clears an earlier error', () async {
    engine.emit(const EngineEvent.error('bad file'));
    // An error before anything loads becomes a failed open after a grace.
    await Future<void>.delayed(
      openFailGrace + const Duration(milliseconds: 100),
    );
    expect(container.read(playerControllerProvider).error, 'bad file');

    await opener().openPaths([file('film.mkv')]);

    expect(container.read(playerControllerProvider).error, isNull);
  });

  group('pickSubtitles', () {
    test('loads the picked subtitle onto the playing video', () async {
      engine
        ..properties['sid'] = '3'
        ..emit(const EngineEvent.duration(Duration(minutes: 20)));
      await Future<void>.delayed(Duration.zero);
      final srt = file('film.en.srt');
      picker.result = [srt];

      final result = await opener().pickSubtitles(label: 'Subtitles');

      expect(picker.lastKind, 'subtitles');
      expect(picker.lastLabel, 'Subtitles');
      expect(result.valueOrNull, OpenOutcome.subtitle);
      expect(calls(), ['command([[sub-add, $srt, select]])']);
      final state = container.read(playerControllerProvider);
      expect(state.selectedSubtitleId, '3');
      expect(state.subtitlesVisible, isTrue);
    });

    test('cancelling loads nothing', () async {
      final result = await opener().pickSubtitles(label: 'Subtitles');
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(calls(), isEmpty);
    });

    test('a failing dialog is an error', () async {
      picker.error = Exception('no portal');
      final result = await opener().pickSubtitles(label: 'Subtitles');
      expect(result.errorOrNull?.code, LumeErrorCode.unknown);
    });
  });
}
