import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/video_player/application/subtitle_sync.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/watch_session_scope.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:lume/services/sync_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

import 'support/fake_sync_tools.dart';
import 'support/talk.dart';

class MockPlayer extends Mock implements Player {}

const _key = '8e245d9679d31e12';

/// When the video's lines are spoken; its subtitles show them 2 s late.
final _lines = talk(5);

/// The stand-in alass/ffmpeg/ffprobe (support/fake_sync_tools.dart) are
/// shebang Python scripts, which Windows can't start. The tests that run
/// them are skipped there, as in sync_service_test.dart.
final _standInsArePosixScripts = Platform.isWindows;

void main() {
  late FakeEngine engine;
  late ProviderContainer container;
  late AppDatabase database;
  late FakeSyncTools tools;
  late Directory dir;
  late String video;
  late String sidecar;

  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  setUp(() async {
    tools = await FakeSyncTools.create();
    database = AppDatabase.forTesting();
    dir = Directory.systemTemp.createTempSync('lume_sync_ui_');
    video = p.join(dir.path, 'Talk.mkv');
    File(video).writeAsStringSync('video');
    sidecar = p.join(dir.path, 'Talk.en.srt');
    File(sidecar).writeAsStringSync(srtOf(_lines, shift: 2));
    tools.speechAt(_lines, length: _lines.last.$2 + 10);
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [
        // The real keychain does disk work that fake time never finishes.
        secureStoreProvider.overrideWithValue(MemorySecureStore()),
        playerEngineProvider.overrideWithValue(engine),
        appDatabaseProvider.overrideWithValue(database),
        mediaKeyHasherProvider.overrideWithValue((path) async => _key),
        syncServiceProvider.overrideWithValue(
          SyncService(tools: tools.locator),
        ),
        syncedDirProvider.overrideWithValue(
          (key) async => Directory(p.join(dir.path, 'synced', key)),
        ),
      ],
    );
  });

  var disposed = false;

  tearDown(() async {
    if (!disposed) container.dispose();
    disposed = false;
    await engine.dispose();
    await database.close();
    dir.deleteSync(recursive: true);
    tools.dispose();
  });

  /// mpv's track-list with one subtitle track, id 1.
  void track({
    bool external = true,
    String? file,
    int? ffIndex,
    bool image = false,
  }) {
    engine.properties.addAll({
      'track-list/count': '1',
      'track-list/0/type': 'sub',
      'track-list/0/id': '1',
      'track-list/0/external': external ? 'yes' : 'no',
      'track-list/0/external-filename': file ?? '',
      'track-list/0/ff-index': ffIndex == null ? '' : '$ffIndex',
      'track-list/0/image': image ? 'yes' : 'no',
      'track-list/0/codec': image ? 'hdmv_pgs_subtitle' : 'subrip',
    });
  }

  Future<void> pump(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(800, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container
      ..read(playerControllerProvider)
      ..read(watchSessionProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: WatchSessionScope(
            child: Scaffold(
              body: Center(
                child: FloatingPanel(home: panelHomePage(), semanticLabel: 'p'),
              ),
            ),
          ),
        ),
      ),
    );
    engine
      ..emit(EngineEvent.playlist(Playlist([Media(video)])))
      ..emit(const EngineEvent.duration(Duration(minutes: 1)))
      ..emit(
        const EngineEvent.tracks(
          Tracks(subtitle: [SubtitleTrack('1', null, 'eng')]),
        ),
      )
      ..emit(
        const EngineEvent.track(
          Track(
            audio: AudioTrack('no', null, null),
            subtitle: SubtitleTrack('1', null, 'eng'),
          ),
        ),
      );
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Subtitles'));
    await tester.pumpAndSettle();
    final sync = find.text('Sync subtitle to audio');
    await tester.ensureVisible(sync);
    await tester.pumpAndSettle();
    await tester.tap(sync);
    await tester.pumpAndSettle();
  }

  /// Lets the stand-in tools run (real processes) until [done].
  Future<void> waitFor(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 120 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// Ends the test: the session's output check runs on a timer until the
  /// container goes.
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    disposed = true;
  }

  SubtitleSyncState syncState() => container.read(subtitleSyncProvider);

  testWidgets('Start sync loads the synced file and tells the shift', (
    tester,
  ) async {
    track(file: sidecar);
    await pump(tester);
    engine.properties['sid'] = '2';
    await tester.tap(find.byKey(const ValueKey('sync-start')));
    await tester.pump();
    expect(find.byKey(const ValueKey('sync-running')), findsOneWidget);
    expect(find.text('Lining up subtitles…'), findsOneWidget);

    await waitFor(tester, () => syncState().report != null);
    await tester.pump();
    final synced = p.join(dir.path, 'synced', _key, 'Talk.en.synced.srt');
    expect(syncState().report?.outcome?.path, synced);
    // Matched in Lume: ffmpeg reads the sound, no alass.
    final ffmpeg = (tools.calls.single['args'] as List).cast<String>();
    expect(ffmpeg, containsAllInOrder(['-i', video]));
    expect(ffmpeg.last, 'pipe:1');
    expect(calls(), contains('command([[sub-add, $synced, select]])'));
    expect(calls(), contains('setProperty([sub-delay, 0.0])'));
    final rows = await tester.runAsync(
      () => database.mediaDao.listExternalSubtitles(_key),
    );
    expect(rows!.map((r) => (r.path, r.source)), [(synced, 'synced')]);
    // In the toast and on the Sync page, beside its 0.0s offset.
    expect(find.text('Subtitles shifted by -2.0s'), findsNWidgets(2));
    expect(find.byKey(const ValueKey('sync-result')), findsOneWidget);
    expect(find.byKey(const ValueKey('sync-start')), findsOneWidget);
    await finish(tester);
  }, skip: _standInsArePosixScripts);

  testWidgets('Deep sync runs alass with splits', (tester) async {
    track(file: sidecar);
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('sync-deep')));
    await tester.pump();
    expect(find.text('Deep sync running…'), findsOneWidget);
    await waitFor(tester, () => syncState().report != null);
    await tester.pump();
    final alass = (tools.calls.single['args'] as List).cast<String>();
    expect(alass, isNot(contains('--no-splits')));
    expect(syncState().report?.mode, SyncMode.deep);
    await finish(tester);
  }, skip: _standInsArePosixScripts);

  testWidgets('embedded subtitles are taken out and synced', (tester) async {
    tools.embeddedSubtitles(srtOf(_lines, shift: 2));
    track(external: false, ffIndex: 2);
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('sync-start')));
    await waitFor(tester, () => syncState().report != null);
    await tester.pump();
    expect(tools.calls.map((c) => c['tool']), ['ffmpeg', 'ffmpeg']);
    expect(
      syncState().report?.outcome?.path,
      p.join(dir.path, 'synced', _key, 'Talk.synced.srt'),
    );
    await finish(tester);
  }, skip: _standInsArePosixScripts);

  testWidgets('image subtitles are refused without running a tool', (
    tester,
  ) async {
    track(external: false, ffIndex: 2, image: true);
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('sync-start')));
    await waitFor(tester, () => syncState().report != null);
    await tester.pump();
    expect(tools.calls, isEmpty);
    expect(
      find.textContaining("Can't auto-sync image subtitles"),
      findsNWidgets(2),
    );
    await finish(tester);
  });

  testWidgets('a failed sync offers Deep sync and manual adjusting', (
    tester,
  ) async {
    track(file: sidecar);
    // A video with no sound: fails for another reason than a mismatch.
    tools
      ..setMode('fail')
      ..speechAt(const [], length: 0);
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('sync-start')));
    await waitFor(tester, () => syncState().report != null);
    await tester.pump();
    expect(syncState().report?.succeeded, isFalse);
    expect(find.text("Couldn't sync these subtitles."), findsNWidgets(2));
    expect(find.text('Try Deep sync'), findsOneWidget);
    expect(find.text('Adjust manually'), findsOneWidget);

    tools.setMode('ok');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Try Deep sync'));
    await tester.pump();
    expect(syncState().running, SyncMode.deep);
    await waitFor(tester, () => syncState().running == null);
    await finish(tester);
  }, skip: _standInsArePosixScripts);

  testWidgets('Cancel stops the sync and leaves no toast', (tester) async {
    track(file: sidecar);
    tools.setMode('hang');
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('sync-start')));
    await waitFor(tester, () => tools.calls.isNotEmpty);
    await tester.tap(find.byKey(const ValueKey('sync-cancel')));
    await waitFor(tester, () => syncState().running == null);
    await tester.pump();
    expect(syncState().report, isNull);
    expect(find.byKey(const ValueKey('sync-start')), findsOneWidget);
    expect(calls().where((c) => c.contains('sub-add')), isEmpty);
    await finish(tester);
  }, skip: _standInsArePosixScripts);

  testWidgets("subtitles for another cut say they don't match", (tester) async {
    File(sidecar).writeAsStringSync(srtOf(talk(77)));
    track(file: sidecar);
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('sync-start')));
    await waitFor(tester, () => syncState().report != null);
    await tester.pump();
    expect(syncState().report?.error?.cause, isA<SyncNoMatch>());
    expect(
      find.text(
        "These subtitles don't match the speech. They may be for another "
        'version of the video.',
      ),
      findsNWidgets(2),
    );
    expect(find.text('Try Deep sync'), findsOneWidget);
    await finish(tester);
  }, skip: _standInsArePosixScripts);

  testWidgets('missing tools say so', (tester) async {
    container.updateOverrides([
      secureStoreProvider.overrideWithValue(MemorySecureStore()),
      playerEngineProvider.overrideWithValue(engine),
      appDatabaseProvider.overrideWithValue(database),
      mediaKeyHasherProvider.overrideWithValue((path) async => _key),
      syncServiceProvider.overrideWithValue(
        SyncService(tools: tools.locatorWithout('ffmpeg')),
      ),
      syncedDirProvider.overrideWithValue(
        (key) async => Directory(p.join(dir.path, 'synced', key)),
      ),
    ]);
    track(file: sidecar);
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('sync-start')));
    await waitFor(tester, () => syncState().report != null);
    await tester.pump();
    expect(syncState().report?.error?.code.name, 'toolMissing');
    await finish(tester);
  });
}
