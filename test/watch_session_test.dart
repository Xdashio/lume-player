import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' show AppDatabase, MediaFile;
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:lume/services/video_thumbnails.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

class MockPlayer extends Mock implements Player {}

/// Settings that load only when the test says so.
class SlowSettings extends AppSettingsController {
  SlowSettings(this.loaded);

  final Completer<AppSettings> loaded;

  @override
  Future<AppSettings> build() => loaded.future;
}

/// Comfortably past the controller's 250ms position throttle.
const _afterThrottle = Duration(milliseconds: 300);
const _tick = Duration(milliseconds: 30);
const _duration = Duration(minutes: 3);

void main() {
  late Directory dir;
  late Directory thumbs;
  late AppDatabase db;
  late FakeEngine engine;
  late ProviderContainer container;

  String video(String name) {
    final file = File(p.join(dir.path, name))..writeAsStringSync('x');
    return file.path;
  }

  String keyOf(String path) => 'key-${p.basename(path)}';

  ResumeOffer? offer() => container.read(watchSessionProvider);
  WatchSession session() => container.read(watchSessionProvider.notifier);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();
  Future<MediaFile?> row(String path) => db.mediaDao.getByKey(keyOf(path));

  Future<void> emit(EngineEvent event, {Duration wait = _tick}) async {
    engine.emit(event);
    await Future<void>.delayed(wait);
  }

  /// Opens [path] the way the app does, then loads it with [duration].
  Future<void> open(String path, {Duration duration = _duration}) async {
    await container.read(playerControllerProvider.notifier).open([path]);
    await emit(EngineEvent.playlist(Playlist([Media(path)])));
    await emit(EngineEvent.duration(duration));
  }

  Future<void> position(Duration at) =>
      emit(EngineEvent.position(at), wait: _afterThrottle);

  /// Saves a position for [path] as an earlier watch would have.
  Future<void> watchedBefore(String path, Duration at) async {
    final service = container.read(mediaHistoryServiceProvider);
    await service.register(path);
    await service.savePosition(keyOf(path), at, _duration);
  }

  Future<void> start({
    String resume = 'ask',
    Completer<AppSettings>? settings,
    FrameJudge? judge,
  }) async {
    await SettingsService(db).setResume(resume);
    container = ProviderContainer(
      overrides: [
        if (settings != null)
          appSettingsControllerProvider.overrideWith(
            () => SlowSettings(settings),
          ),
        playerEngineProvider.overrideWithValue(engine),
        appDatabaseProvider.overrideWithValue(db),
        mediaKeyHasherProvider.overrideWithValue((path) async => keyOf(path)),
        thumbnailsDirProvider.overrideWith((ref) async => thumbs),
        frameJudgeProvider.overrideWithValue(judge ?? (_) async => true),
      ],
    )..read(watchSessionProvider);
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lume_watch_');
    thumbs = Directory(p.join(dir.path, 'thumbnails'));
    db = AppDatabase.forTesting();
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  group('resume', () {
    test('a new file is registered and starts at the beginning', () async {
      await start();
      final a = video('a.mkv');
      await open(a);

      expect(offer(), isNull);
      final saved = await row(a);
      expect(saved?.path, a);
      expect(saved?.lastPlayedAt, isNotNull);
      expect(calls().where((c) => c.startsWith('seek')), isEmpty);
    });

    test('a file that fails to open is kept off Recent (P8-06)', () async {
      await start();
      final bad = video('bad.mkv');
      await container.read(playerControllerProvider.notifier).open([bad]);
      await emit(EngineEvent.playlist(Playlist([Media(bad)])));
      await emit(const EngineEvent.error('Failed to recognize file format.'));
      await Future<void>.delayed(
        openFailGrace + const Duration(milliseconds: 150),
      );

      expect(container.read(playerControllerProvider).openFailed, isTrue);
      expect((await row(bad))?.lastPlayedAt, isNull);
    });

    test('ask: a file stopped partway offers to resume', () async {
      await start();
      final a = video('a.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      await open(a);

      expect(offer(), (path: a, position: const Duration(seconds: 65)));

      await session().resume();
      expect(offer(), isNull);
      expect(calls(), contains('seek([0:01:05.000000])'));
    });

    test('ask: Start over keeps playing from the start', () async {
      await start();
      final a = video('a.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      await open(a);

      session().startOver();
      expect(offer(), isNull);
      expect(calls().where((c) => c.startsWith('seek')), isEmpty);
    });

    test('always: seeks without asking', () async {
      await start(resume: 'always');
      final a = video('a.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      await open(a);

      expect(offer(), isNull);
      expect(calls(), contains('seek([0:01:05.000000])'));
    });

    test('never: starts at the beginning', () async {
      await start(resume: 'never');
      final a = video('a.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      await open(a);

      expect(offer(), isNull);
      expect(calls().where((c) => c.startsWith('seek')), isEmpty);
    });

    test('startNext: resume seeks even when set to never (V-05)', () async {
      await start(resume: 'never');
      final a = video('a.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      session().startNext(a, fromStart: false);
      await open(a);

      expect(offer(), isNull);
      expect(calls(), contains('seek([0:01:05.000000])'));
    });

    test('startNext: from the start skips the offer, once (V-05)', () async {
      await start();
      final a = video('a.mkv');
      final b = video('b.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      await watchedBefore(b, const Duration(seconds: 65));
      session().startNext(a, fromStart: true);
      await open(a);

      expect(offer(), isNull);
      expect(calls().where((c) => c.startsWith('seek')), isEmpty);

      // The pick is used up: the next open follows the setting again.
      await open(b);
      expect(offer()?.path, b);
    });

    test('startNext for another file is dropped', () async {
      await start();
      final a = video('a.mkv');
      final b = video('b.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      session().startNext(b, fromStart: true);
      await open(a);

      expect(offer()?.path, a);
    });

    test('no offer under 30s or at 95%', () async {
      await start();
      final early = video('early.mkv');
      final done = video('done.mkv');
      await watchedBefore(early, const Duration(seconds: 20));
      await watchedBefore(done, const Duration(seconds: 172));

      await open(early);
      expect(offer(), isNull);
      await open(done);
      expect(offer(), isNull);
    });

    test('opening the same file again asks again', () async {
      await start();
      final a = video('a.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      await open(a);
      await session().resume();

      await open(a);
      expect(offer(), (path: a, position: const Duration(seconds: 65)));
    });
  });

  group('saving the position', () {
    test('every 5s of playback', () async {
      await start();
      final a = video('a.mkv');
      await open(a);
      await emit(const EngineEvent.playing(true));

      await position(const Duration(seconds: 3));
      expect((await row(a))!.lastPositionMs, 0);

      await position(const Duration(seconds: 6));
      expect((await row(a))!.lastPositionMs, 6000);
      expect((await row(a))!.durationMs, _duration.inMilliseconds);

      await position(const Duration(seconds: 9));
      expect((await row(a))!.lastPositionMs, 6000);

      await position(const Duration(seconds: 12));
      expect((await row(a))!.lastPositionMs, 12000);
    });

    test('on pause', () async {
      await start();
      final a = video('a.mkv');
      await open(a);
      await emit(const EngineEvent.playing(true));
      await position(const Duration(seconds: 3));

      await emit(const EngineEvent.playing(false));
      expect((await row(a))!.lastPositionMs, 3000);
    });

    test('when another file opens, and on close (flush)', () async {
      await start();
      final a = video('a.mkv');
      final b = video('b.mkv');
      await open(a);
      await position(const Duration(seconds: 42));

      await open(b);
      expect((await row(a))!.lastPositionMs, 42000);

      await position(const Duration(seconds: 7));
      await session().flush();
      expect((await row(b))!.lastPositionMs, 7000);
    });

    test('when Back stops the video', () async {
      await start();
      final a = video('a.mkv');
      await open(a);
      await emit(const EngineEvent.playing(true));
      await position(const Duration(seconds: 3));

      await container.read(playerControllerProvider.notifier).stopVideo();
      await Future<void>.delayed(_tick);
      expect((await row(a))!.lastPositionMs, 3000);
      expect(container.read(playerControllerProvider).media, isNull);
    });

    test('marks the file completed at 95%', () async {
      await start();
      final a = video('a.mkv');
      await open(a);
      await position(const Duration(seconds: 175));
      await session().flush();

      expect((await row(a))!.completed, isTrue);
    });

    test('nothing is saved before the resume choice is made', () async {
      final settings = Completer<AppSettings>();
      await start(settings: settings);
      final a = video('a.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      await open(a);
      await emit(const EngineEvent.playing(true));
      await position(const Duration(seconds: 6));
      await emit(const EngineEvent.playing(false));
      expect((await row(a))!.lastPositionMs, 65000);

      settings.complete(const AppSettings(resume: 'always'));
      await Future<void>.delayed(_tick);
      await session().flush();
      expect((await row(a))!.lastPositionMs, 65000);
      expect(calls(), contains('seek([0:01:05.000000])'));
    });

    test('nothing is saved while the resume toast asks', () async {
      await start();
      final a = video('a.mkv');
      await watchedBefore(a, const Duration(seconds: 65));
      await open(a);
      await emit(const EngineEvent.playing(true));
      await position(const Duration(seconds: 6));
      await emit(const EngineEvent.playing(false));
      await session().flush();

      expect((await row(a))!.lastPositionMs, 65000);
    });
  });

  group('thumbnail', () {
    String target(String path) => p.join(thumbs.path, '${keyOf(path)}-2.jpg');
    Iterable<String> shots() => calls().where((c) => c.contains('screenshot'));

    /// Waits until [n] screenshots were asked for: the capture runs
    /// async, and a fixed wait is too short on a slow, busy machine.
    Future<void> shotsReach(int n) async {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (shots().length < n && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(_tick);
      }
    }

    Future<void> playFrom(String path) async {
      await open(path);
      await emit(const EngineEvent.playing(true));
    }

    test('taken after 3s of steady play past 10%, once', () async {
      await start();
      final a = video('a.mkv');
      await playFrom(a);

      await position(const Duration(seconds: 10));
      await position(const Duration(seconds: 20));
      await position(const Duration(seconds: 22));
      expect(shots(), isEmpty);

      await position(const Duration(milliseconds: 23500));
      await shotsReach(1);
      expect(
        calls(),
        contains('command([[screenshot-to-file, ${target(a)}, video]])'),
      );
      expect(thumbs.existsSync(), isTrue);

      await position(const Duration(seconds: 30));
      expect(shots(), hasLength(1));
    });

    test('a jump (resume or seek) starts the wait again', () async {
      await start();
      final a = video('a.mkv');
      await playFrom(a);

      await position(const Duration(seconds: 20));
      await position(const Duration(seconds: 22));
      await position(const Duration(seconds: 90));
      await position(const Duration(seconds: 92));
      expect(shots(), isEmpty);

      await position(const Duration(milliseconds: 93500));
      await shotsReach(1);
      expect(shots(), hasLength(1));
    });

    test('nothing while paused', () async {
      await start();
      final a = video('a.mkv');
      await open(a);
      await position(const Duration(seconds: 20));
      await position(const Duration(seconds: 25));
      expect(shots(), isEmpty);
    });

    test('a dark or flat frame is retaken 30s later', () async {
      final verdicts = [false, true];
      await start(judge: (_) async => verdicts.removeAt(0));
      final a = video('a.mkv');
      await playFrom(a);

      await position(const Duration(seconds: 20));
      await position(const Duration(seconds: 22));
      await position(const Duration(seconds: 24));
      await shotsReach(1);
      expect(shots(), hasLength(1));

      // Retried from 30s on (24s + 30s), after 3s of steady play again.
      for (var s = 26; s <= 56; s += 2) {
        await position(Duration(seconds: s));
      }
      expect(shots(), hasLength(1));

      await position(const Duration(seconds: 58));
      await shotsReach(2);
      expect(shots(), hasLength(2));
      expect(verdicts, isEmpty);
    });

    test('a new frame replaces a thumbnail from before', () async {
      final a = video('a.mkv');
      await start(
        judge: (frame) async {
          frame.writeAsStringSync('jpg');
          return true;
        },
      );
      thumbs.createSync();
      final legacy = File(p.join(thumbs.path, '${keyOf(a)}.jpg'))
        ..writeAsStringSync('old');
      await playFrom(a);
      await position(const Duration(seconds: 20));
      await position(const Duration(seconds: 22));
      await position(const Duration(seconds: 24));
      await shotsReach(1);

      expect(shots(), hasLength(1));
      expect(File(target(a)).existsSync(), isTrue);
      expect(legacy.existsSync(), isFalse);
    });

    test('an existing thumbnail is kept', () async {
      await start();
      final a = video('a.mkv');
      thumbs.createSync();
      File(target(a)).writeAsStringSync('jpg');
      await playFrom(a);

      await position(const Duration(seconds: 20));
      await position(const Duration(seconds: 22));
      await position(const Duration(seconds: 24));
      await Future<void>.delayed(_tick);
      expect(shots(), isEmpty);
    });
  });

  group('audio choice', () {
    const tracks = Tracks(
      audio: [
        AudioTrack('auto', null, null),
        AudioTrack('no', null, null),
        AudioTrack('1', null, 'eng'),
        AudioTrack('2', 'Commentary', 'jpn'),
      ],
    );

    Future<void> loadTracks({String selected = '1'}) async {
      await emit(const EngineEvent.tracks(tracks));
      await emit(
        EngineEvent.track(
          Track(
            audio: AudioTrack(selected, null, null),
            subtitle: const SubtitleTrack('no', null, null),
          ),
        ),
      );
    }

    PlayerController controller() =>
        container.read(playerControllerProvider.notifier);

    test('rememberAudio saves the track and delay for the file', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await loadTracks();
      await controller().selectAudioTrack(2);
      await controller().setAudioDelay(-120);
      await session().rememberAudio();
      final prefs = await db.mediaDao.getPrefs(keyOf(a));
      expect(prefs?.audioTrack, 2);
      expect(prefs?.audioDelayMs, -120);
    });

    test('reopening the file restores the track and delay', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await loadTracks();
      await controller().selectAudioTrack(2);
      await controller().setAudioDelay(200);
      await session().rememberAudio();

      final b = video('b.mp4');
      await open(b);
      expect(
        container.read(playerControllerProvider).audioDelayMs,
        0,
        reason: 'a new file starts with no audio delay',
      );

      engine.clearCalls();
      await open(a);
      await loadTracks();
      final state = container.read(playerControllerProvider);
      expect(state.selectedAudioId, '2');
      expect(state.audioDelayMs, 200);
      expect(calls(), contains('setAudioTrack([2])'));
      expect(calls(), contains('setProperty([audio-delay, 0.235])'));
    });

    test('waits past the loading track list before restoring', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await loadTracks();
      await controller().selectAudioTrack(2);
      await session().rememberAudio();
      await open(video('b.mp4'));
      engine.clearCalls();
      await open(a);
      // What mpv reports while the file loads: no real tracks yet.
      await emit(const EngineEvent.tracks(Tracks()));
      await emit(const EngineEvent.track(Track()));
      expect(calls().where((c) => c.startsWith('setAudioTrack')), isEmpty);
      await loadTracks();
      expect(calls(), contains('setAudioTrack([2])'));
      expect(container.read(playerControllerProvider).selectedAudioId, '2');
    });

    test('a file with no saved choice keeps what mpv picked', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      engine.clearCalls();
      await loadTracks();
      expect(calls().where((c) => c.startsWith('setAudioTrack')), isEmpty);
      expect(await db.mediaDao.getPrefs(keyOf(a)), isNull);
    });

    test('a saved track missing from the file is ignored', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await loadTracks();
      await controller().selectAudioTrack(2);
      await session().rememberAudio();
      await open(video('b.mp4'));
      engine.clearCalls();
      await open(a);
      await emit(
        const EngineEvent.tracks(Tracks(audio: [AudioTrack('1', null, 'eng')])),
      );
      expect(calls().where((c) => c.startsWith('setAudioTrack')), isEmpty);
    });
  });

  group('subtitle choice', () {
    const tracks = Tracks(
      subtitle: [
        SubtitleTrack('auto', null, null),
        SubtitleTrack('no', null, null),
        SubtitleTrack('1', null, 'eng'),
        SubtitleTrack('2', 'SDH', 'eng'),
      ],
    );

    Future<void> loadTracks({String selected = '1'}) async {
      await emit(const EngineEvent.tracks(tracks));
      await emit(
        EngineEvent.track(
          Track(
            audio: const AudioTrack('no', null, null),
            subtitle: SubtitleTrack(selected, null, null),
          ),
        ),
      );
    }

    PlayerController controller() =>
        container.read(playerControllerProvider.notifier);
    List<String> subCalls() =>
        calls().where((c) => c.startsWith('setSubtitleTrack')).toList();

    test('rememberSubtitles saves the track, or no for off', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await loadTracks();
      await controller().selectSubtitleTrack(2);
      await session().rememberSubtitles();
      expect((await db.mediaDao.getPrefs(keyOf(a)))?.subTrack, '2');
      await controller().selectSubtitleTrack(null);
      await session().rememberSubtitles();
      expect((await db.mediaDao.getPrefs(keyOf(a)))?.subTrack, 'no');
    });

    test('saving subtitles keeps the saved audio choice', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await loadTracks();
      await controller().setAudioDelay(80);
      await session().rememberAudio();
      await controller().selectSubtitleTrack(2);
      await session().rememberSubtitles();
      final prefs = await db.mediaDao.getPrefs(keyOf(a));
      expect(prefs?.audioDelayMs, 80);
      expect(prefs?.subTrack, '2');
    });

    test('reopening the file restores the track', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await loadTracks();
      await controller().selectSubtitleTrack(2);
      await session().rememberSubtitles();
      await open(video('b.mp4'));
      engine.clearCalls();
      await open(a);
      // While the file loads mpv lists no real tracks yet.
      await emit(const EngineEvent.tracks(Tracks()));
      await emit(const EngineEvent.track(Track()));
      expect(subCalls(), isEmpty);
      await loadTracks();
      expect(subCalls(), ['setSubtitleTrack([2])']);
      expect(container.read(playerControllerProvider).selectedSubtitleId, '2');
    });

    test('a saved off turns off the track mpv picked', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await loadTracks();
      await controller().selectSubtitleTrack(null);
      await session().rememberSubtitles();
      await open(video('b.mp4'));
      engine.clearCalls();
      await open(a);
      await loadTracks();
      expect(subCalls(), ['setSubtitleTrack([null])']);
      expect(container.read(playerControllerProvider).selectedSubtitleId, 'no');
    });

    test('restoring leaves hidden subtitles hidden', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await loadTracks();
      await controller().selectSubtitleTrack(2);
      await session().rememberSubtitles();
      controller().toggleSubtitles();
      await open(video('b.mp4'));
      await open(a);
      await loadTracks();
      final state = container.read(playerControllerProvider);
      expect(state.selectedSubtitleId, '2');
      expect(state.subtitlesVisible, isFalse);
    });

    test("no saved choice or a missing track keeps mpv's pick", () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      engine.clearCalls();
      await loadTracks();
      expect(subCalls(), isEmpty);

      await controller().selectSubtitleTrack(2);
      await session().rememberSubtitles();
      await open(video('b.mp4'));
      engine.clearCalls();
      await open(a);
      await emit(
        const EngineEvent.tracks(
          Tracks(subtitle: [SubtitleTrack('1', null, 'eng')]),
        ),
      );
      await emit(
        const EngineEvent.track(
          Track(subtitle: SubtitleTrack('1', null, null)),
        ),
      );
      expect(subCalls(), isEmpty);
    });
  });

  group('subtitle offset', () {
    PlayerController controller() =>
        container.read(playerControllerProvider.notifier);

    test('rememberSubtitleDelay saves the offset in ms for the file', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await controller().nudgeSubtitleDelay(1);
      await controller().nudgeSubtitleDelay(0.1);
      await session().rememberSubtitleDelay();
      expect((await db.mediaDao.getPrefs(keyOf(a)))?.subDelayMs, 1100);
    });

    test('saving the offset keeps the other saved choices', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await container
          .read(mediaHistoryServiceProvider)
          .saveSubtitlePrefs(keyOf(a), subTrack: '2');
      await controller().setSubtitleDelay(-0.4);
      await session().rememberSubtitleDelay();
      final prefs = await db.mediaDao.getPrefs(keyOf(a));
      expect(prefs?.subTrack, '2');
      expect(prefs?.subDelayMs, -400);
    });

    test('a new file starts at 0, reopening puts the offset back', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      await controller().setSubtitleDelay(1.2);
      await session().rememberSubtitleDelay();

      engine.clearCalls();
      await open(video('b.mp4'));
      expect(container.read(playerControllerProvider).subDelay, 0);
      expect(calls(), contains('setProperty([sub-delay, 0.0])'));

      engine.clearCalls();
      await open(a);
      expect(container.read(playerControllerProvider).subDelay, 1.2);
      expect(calls(), contains('setProperty([sub-delay, 1.2])'));
    });

    test('a file with no saved offset stays at 0', () async {
      await start(resume: 'never');
      engine.clearCalls();
      await open(video('a.mp4'));
      expect(container.read(playerControllerProvider).subDelay, 0);
      expect(calls().where((c) => c.contains('sub-delay')), isEmpty);
    });
  });

  group('loaded subtitle files', () {
    PlayerController controller() =>
        container.read(playerControllerProvider.notifier);
    List<String> subAdds() =>
        calls().where((c) => c.contains('sub-add')).toList();

    test('a loaded file is remembered and chosen for the video', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      final srt = video('a.fr.srt');
      engine.properties['sid'] = '2';
      await session().addSubtitleFile(srt);
      // The same file loaded twice is listed once.
      await session().addSubtitleFile(srt);

      expect(container.read(playerControllerProvider).selectedSubtitleId, '2');
      final rows = await db.mediaDao.listExternalSubtitles(keyOf(a));
      expect(rows.map((r) => (r.path, r.source)), [(srt, 'upload')]);
      expect((await db.mediaDao.getPrefs(keyOf(a)))?.subTrack, 'file:$srt');
    });

    test('reopening loads the files again, the chosen one shown', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      final first = video('first.srt');
      final second = video('second.srt');
      await session().addSubtitleFile(first);
      await session().addSubtitleFile(second);
      await open(video('b.mp4'));
      engine.clearCalls();

      await open(a);
      expect(subAdds(), [
        'command([[sub-add, $first, auto]])',
        'command([[sub-add, $second, select]])',
      ]);
    });

    test('a file picked by its track is saved as that file', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      final srt = video('extra.srt');
      await session().addSubtitleFile(srt);
      await emit(
        const EngineEvent.tracks(
          Tracks(
            subtitle: [
              SubtitleTrack('1', null, 'eng'),
              SubtitleTrack('2', 'extra.srt', null),
            ],
          ),
        ),
      );
      await controller().selectSubtitleTrack(1);
      await session().rememberSubtitles();
      expect((await db.mediaDao.getPrefs(keyOf(a)))?.subTrack, '1');
      await controller().selectSubtitleTrack(2);
      await session().rememberSubtitles();
      expect((await db.mediaDao.getPrefs(keyOf(a)))?.subTrack, 'file:$srt');
    });

    test('a file that is gone is skipped, a chosen track still wins', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      final gone = video('gone.srt');
      final kept = video('kept.srt');
      await session().addSubtitleFile(gone);
      await session().addSubtitleFile(kept);
      await controller().selectSubtitleTrack(null);
      await session().rememberSubtitles();
      File(gone).deleteSync();
      await open(video('b.mp4'));
      engine.clearCalls();

      await open(a);
      expect(subAdds(), ['command([[sub-add, $kept, auto]])']);
    });

    test('waits for mpv to load the video first', () async {
      await start(resume: 'never');
      final a = video('a.mp4');
      await open(a);
      final srt = video('a.srt');
      await session().addSubtitleFile(srt);
      await open(video('b.mp4'));
      engine.clearCalls();
      await container.read(playerControllerProvider.notifier).open([a]);
      await emit(EngineEvent.playlist(Playlist([Media(a)])));
      await emit(const EngineEvent.tracks(Tracks()));
      expect(subAdds(), isEmpty, reason: 'no duration yet');
      await emit(const EngineEvent.duration(_duration));
      expect(subAdds(), ['command([[sub-add, $srt, select]])']);
    });
  });
}
