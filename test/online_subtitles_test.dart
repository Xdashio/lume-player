import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/online_subtitles_page.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

import 'support/fake_os_client.dart';

class MockPlayer extends Mock implements Player {}

const _offline = LumeError(code: LumeErrorCode.network, message: 'offline');

void main() {
  late FakeEngine engine;
  late ProviderContainer container;
  late AppDatabase database;
  late FakeOsClient client;
  late Directory dir;

  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  setUp(() {
    database = AppDatabase.forTesting();
    client = FakeOsClient()
      ..byHash = Result.success(
        OsSearchPage(
          results: [
            sub(11, 'en', downloads: 50, fileName: 'a.srt'),
            sub(12, 'en', downloads: 900, hash: true, fileName: 'b.srt'),
            sub(21, 'fr', downloads: 10),
          ],
        ),
      );
    dir = Directory.systemTemp.createTempSync('lume_online_');
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        appDatabaseProvider.overrideWithValue(database),
        ...onlineOverrides(client, dir),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
    await database.close();
    dir.deleteSync(recursive: true);
  });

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
          home: Scaffold(
            body: Center(
              child: FloatingPanel(home: panelHomePage(), semanticLabel: 'p'),
            ),
          ),
        ),
      ),
    );
    engine
      ..emit(
        EngineEvent.playlist(Playlist([Media('/v/The.Office.S02E05.mkv')])),
      )
      ..emit(const EngineEvent.duration(Duration(minutes: 1)))
      ..emit(
        const EngineEvent.tracks(
          Tracks(subtitle: [SubtitleTrack('1', null, 'jpn')]),
        ),
      )
      ..emit(
        const EngineEvent.track(
          Track(
            audio: AudioTrack('no', null, null),
            subtitle: SubtitleTrack('1', null, null),
          ),
        ),
      );
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Subtitles'));
    await tester.pumpAndSettle();
  }

  PanelRow row(WidgetTester tester, String label) => tester.widget<PanelRow>(
    find.ancestor(of: find.text(label), matching: find.byType(PanelRow)),
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
  }

  testWidgets('opening the page lists online languages with counts', (
    tester,
  ) async {
    await pump(tester);
    expect(client.hashes, ['8e245d9679d31e12']);
    expect(find.text('Online'), findsOneWidget);
    expect(row(tester, 'English').value, '2');
    expect(row(tester, 'French').value, '1');
    // English first: it is the preferred language.
    expect(
      tester.getTopLeft(find.text('English')).dy,
      lessThan(tester.getTopLeft(find.text('French')).dy),
    );
  });

  testWidgets('a name match says so', (tester) async {
    client
      ..byHash = const Result.success(OsSearchPage(results: []))
      ..byQuery = Result.success(OsSearchPage(results: [sub(1, 'es')]));
    await pump(tester);
    expect(client.queries, ['The Office|null|2|5']);
    expect(find.text('Online, matched by name'), findsOneWidget);
    expect(find.text('Spanish'), findsOneWidget);
  });

  testWidgets('nothing found says so', (tester) async {
    client.byHash = const Result.success(OsSearchPage(results: []));
    await pump(tester);
    expect(find.text('No subtitles found online'), findsOneWidget);
  });

  testWidgets('offline shows Retry, which searches again', (tester) async {
    final found = client.byHash;
    client.byHash = const Result.failure(_offline);
    await pump(tester);
    expect(find.text("You're offline"), findsOneWidget);
    client.byHash = found;
    await tap(tester, find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text("You're offline"), findsNothing);
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('no API key says what is missing, without Retry', (tester) async {
    client.byHash = const Result.failure(
      LumeError(code: LumeErrorCode.missingApiKey, message: 'no key'),
    );
    await pump(tester);
    expect(
      find.text('Online search needs an OpenSubtitles API key'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('Add key pastes a key in the panel and searches again '
      '(UX-04)', (tester) async {
    final found = client.byHash;
    client.byHash = const Result.failure(
      LumeError(code: LumeErrorCode.missingApiKey, message: 'no key'),
    );
    await pump(tester);
    await tap(tester, find.text('Add key'));
    await tester.pumpAndSettle();
    expect(find.text('OpenSubtitles API key'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('panel-api-key-save')),
          )
          .onPressed,
      isNull,
      reason: 'nothing typed yet',
    );
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const ValueKey('panel-api-key')),
              matching: find.byType(EditableText),
            ),
          )
          .focusNode
          .hasFocus,
      isTrue,
      reason: 'the key field is ready to paste into',
    );

    client.keyError = const LumeError(
      code: LumeErrorCode.unauthorized,
      message: 'bad',
    );
    await tester.enterText(find.byKey(const ValueKey('panel-api-key')), 'x');
    await tester.pump();
    await tap(tester, find.byKey(const ValueKey('panel-api-key-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('panel-api-key-error')), findsOneWidget);
    expect(client.ownKey, isNull);

    client
      ..keyError = null
      ..byHash = found;
    await tester.enterText(
      find.byKey(const ValueKey('panel-api-key')),
      ' abc123 ',
    );
    await tester.pump();
    await tap(tester, find.byKey(const ValueKey('panel-api-key-save')));
    await tester.pumpAndSettle();
    expect(client.ownKey, 'abc123');
    expect(find.text('OpenSubtitles API key'), findsNothing);
    expect(
      find.text('Online search needs an OpenSubtitles API key'),
      findsNothing,
    );
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('the search box filters tracks and languages', (tester) async {
    await pump(tester);
    await tester.enterText(
      find.byKey(const ValueKey('subtitle-filter')),
      'fre',
    );
    await tester.pumpAndSettle();
    expect(find.text('French'), findsOneWidget);
    expect(find.text('English'), findsNothing);
    expect(find.text('Off'), findsNothing);
    expect(find.text('Upload subtitle file'), findsNothing);
  });

  testWidgets('a result downloads, loads, selects and tells downloads left', (
    tester,
  ) async {
    await pump(tester);
    engine.properties['sid'] = '2';
    await tap(tester, find.text('English'));
    await tester.pumpAndSettle();
    // Exact match first, with its badge.
    expect(find.textContaining('Exact match'), findsOneWidget);
    expect(
      tester.getTopLeft(find.textContaining('900 downloads')).dy,
      lessThan(tester.getTopLeft(find.textContaining('50 downloads')).dy),
    );
    await tap(tester, find.textContaining('900 downloads'));
    // Saving the file is real disk work, which fake time doesn't wait for.
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.textContaining('downloads left').evaluate().isNotEmpty) break;
    }
    await tester.pumpAndSettle();
    expect(client.downloads, [12]);
    final saved = p.join(dir.path, '8e245d9679d31e12', '12.en.srt');
    expect(File(saved).existsSync(), isTrue);
    expect(calls(), contains('command([[sub-add, $saved, select]])'));
    expect(find.text('Loaded · 18 downloads left today'), findsOneWidget);
    // Back on the Subtitles page.
    expect(find.text('Upload subtitle file'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('the download limit shows its reset time', (tester) async {
    await pump(tester);
    client.downloadResult = Result.failure(
      LumeError(
        code: LumeErrorCode.quotaExceeded,
        message: 'limit',
        cause: OsQuota(resetTimeUtc: DateTime.utc(2026, 12, 13, 14, 30)),
      ),
    );
    await tap(tester, find.text('French'));
    await tester.pumpAndSettle();
    await tap(tester, find.textContaining('10 downloads'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Download limit reached. Resets at'), findsOne);
    // Still on the results page.
    expect(find.textContaining('10 downloads'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('Search online looks up a typed title', (tester) async {
    client.byQuery = Result.success(OsSearchPage(results: [sub(31, 'de')]));
    await pump(tester);
    await tap(tester, find.text('Search online'));
    await tester.pumpAndSettle();
    final field = tester.widget<PanelSearchField>(
      find.byKey(const ValueKey('online-title')),
    );
    expect(field.controller.text, 'The Office');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(client.queries, ['The Office|null|2|5']);
    expect(find.text('German'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('online-title')), 'Parks');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(client.queries.last, 'Parks|null|null|null');
  });

  test('shownOnlineFileId reads the saved file name', () {
    const state = PlayerState(
      selectedSubtitleId: '4',
      tracks: Tracks(subtitle: [SubtitleTrack('4', '123.en.srt', 'eng')]),
    );
    expect(shownOnlineFileId(state), 123);
    expect(shownOnlineFileId(state.copyWith(subtitlesVisible: false)), isNull);
  });
}
