import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/widgets/tight_text.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/data/file_manager.dart';
import 'package:lume/features/home/presentation/history_list.dart';
import 'package:lume/features/home/presentation/home_screen.dart';
import 'package:lume/features/home/presentation/recent_videos.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/open_files/data/file_picker.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/player_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

class FakeRecent extends RecentController {
  FakeRecent(this.videos);

  final List<RecentVideo> videos;
  final removed = <String>[];
  final watched = <String, bool>{};
  final hidden = <String>[];

  @override
  Future<Result<void, LumeError>> markWatched(
    String mediaKey, {
    required bool watched,
    String? path,
    int size = 0,
  }) async {
    this.watched[mediaKey] = watched;
    return const Result.success(null);
  }

  @override
  Future<Result<void, LumeError>> hideFromContinue(String mediaKey) async {
    hidden.add(mediaKey);
    return const Result.success(null);
  }

  @override
  Stream<List<RecentVideo>> build() => Stream.value(videos);

  @override
  Future<Result<void, LumeError>> remove(String mediaKey) async {
    removed.add(mediaKey);
    return const Result.success(null);
  }
}

class FakeFileManager implements FileManager {
  bool works = true;
  final revealed = <String>[];

  @override
  Future<bool> reveal(String path) async {
    revealed.add(path);
    return works;
  }
}

class FakePicker implements FilePicker {
  List<String> result = const [];

  @override
  Future<List<String>> pickVideos({required String label}) async => result;

  @override
  Future<List<String>> pickSubtitles({required String label}) async => const [];

  @override
  Future<String?> pickFolder() async => null;

  @override
  Future<String?> pickPlaylistFile({required String label}) async => null;

  @override
  Future<String?> savePlaylistFile({required String suggestedName}) async =>
      null;
}

class PlayerStandIn extends StatelessWidget {
  const PlayerStandIn({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('player'));
}

void main() {
  late Directory dir;
  late FakeEngine engine;
  late FakeFileManager files;
  late FakeRecent recent;
  late FakePicker picker;
  late GoRouter router;

  RecentVideo videoAt(
    String name, {
    Duration position = Duration.zero,
    Duration duration = Duration.zero,
    bool completed = false,
    bool missing = false,
    DateTime? at,
  }) {
    final file = File('${dir.path}/$name.mkv')..writeAsStringSync('x');
    return RecentVideo(
      mediaKey: 'key-$name',
      path: file.path,
      title: name,
      position: position,
      duration: duration,
      completed: completed,
      missing: missing,
      lastPlayed: at,
    );
  }

  Future<void> pumpHome(WidgetTester tester, List<RecentVideo> videos) async {
    recent = FakeRecent(videos);
    final container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        fileManagerProvider.overrideWithValue(files),
        recentControllerProvider.overrideWith(() => recent),
        filePickerProvider.overrideWithValue(picker),
        mediaKeyHasherProvider.overrideWithValue(
          (path) async => 'key-${p.basenameWithoutExtension(path)}',
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: LumeApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lume_recent_');
    engine = FakeEngine();
    files = FakeFileManager();
    picker = FakePicker();
    router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/player', builder: (_, _) => const PlayerStandIn()),
      ],
    );
  });

  tearDown(() {
    router.dispose();
    dir.deleteSync(recursive: true);
  });

  testWidgets('with nothing played, Home is the welcome', (tester) async {
    await pumpHome(tester, const []);

    expect(find.byType(HomeWelcome), findsOneWidget);
    expect(find.byType(RecentVideoCard), findsNothing);
    // UX-14: Open file is the one filled button, Add music folder an
    // outlined one, and the heading keeps its punctuation tight.
    expect(
      tester.widget(find.byKey(const Key('home-open-file'))),
      isA<FilledButton>(),
    );
    expect(
      tester.widget(find.byKey(const Key('home-add-music'))),
      isA<OutlinedButton>(),
    );
    expect(find.byType(TightText), findsOneWidget);
  });

  testWidgets('History lists every video by day, with filter and search', (
    tester,
  ) async {
    final now = DateTime.now();
    await pumpHome(tester, [
      videoAt(
        'Arrival.2016.1080p',
        position: const Duration(minutes: 30),
        duration: const Duration(minutes: 117),
        at: now,
      ),
      videoAt(
        'Heat.1995',
        position: const Duration(minutes: 170),
        duration: const Duration(minutes: 170),
        completed: true,
        at: now.subtract(const Duration(days: 1)),
      ),
      videoAt(
        'Harbor.Lights.S01E04',
        at: now.subtract(const Duration(days: 9)),
      ),
    ]);

    expect(find.text('History'), findsOneWidget);
    expect(find.byType(HistoryRow), findsNWidgets(3));
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsWidgets);
    expect(find.text('Older'), findsOneWidget);
    expect(find.text('26%'), findsOneWidget);
    expect(find.text('Watched'), findsWidgets);
    expect(find.text('Not started'), findsOneWidget);
    expect(find.text('2 h 50 min'), findsOneWidget);

    await tester.tap(find.text('In progress'));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryRow), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.enterText(find.byKey(const Key('history-search')), 'harbor');
    await tester.pumpAndSettle();
    expect(find.byType(HistoryRow), findsOneWidget);
    expect(find.text('S1 E4'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('history-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No videos match \u201czzz\u201d.'), findsOneWidget);
  });

  testWidgets('a History row plays on click', (tester) async {
    await pumpHome(tester, [videoAt('Heat.1995')]);
    await tester.tap(find.byType(HistoryRow));
    await tester.pumpAndSettle();
    expect(engine.calls.single.toString(), contains('Heat.1995'));
  });

  testWidgets('Recent says how much is left, nothing for new or watched', (
    tester,
  ) async {
    await pumpHome(tester, [
      videoAt(
        'Arrival',
        position: const Duration(hours: 1, minutes: 2, seconds: 13),
        duration: const Duration(hours: 2),
      ),
      videoAt(
        'Heat',
        position: const Duration(minutes: 170),
        duration: const Duration(minutes: 170),
        completed: true,
      ),
      videoAt('Brand new'),
    ]);

    expect(find.text('Recent'), findsOneWidget);
    // Only Arrival is unfinished: it is the one Continue watching card,
    // and History lists all three.
    expect(find.byType(RecentVideoCard), findsOneWidget);
    expect(find.byType(HistoryRow), findsNWidgets(3));
    expect(find.text('Continue watching'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(RecentVideoCard)).dy,
      lessThan(tester.getTopLeft(find.text('History')).dy),
    );
    expect(find.text('58 min left'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
    expect(find.textContaining('Open file'), findsOneWidget);
    expect(find.byType(HomeWelcome), findsNothing);
  });

  testWidgets('cards show the title without release tags, and the year', (
    tester,
  ) async {
    const raw = 'Captain.America.Civil.War.2016.PROPER.REMASTERED.1080p.x265';
    await pumpHome(tester, [
      videoAt(
        raw,
        position: const Duration(minutes: 40),
        duration: const Duration(minutes: 147),
      ),
      videoAt('Harbor.Lights.S01E04.720p.WEB-DL'),
    ]);
    // Once on its Continue watching card, once in History.
    expect(find.text('Captain America Civil War'), findsNWidgets(2));
    expect(find.text('2016'), findsNWidgets(2));
    expect(find.text('1 h 47 min left'), findsOneWidget);
    expect(find.text(raw), findsNothing);
    expect(find.text('Harbor Lights'), findsOneWidget);
    expect(find.text('S1 E4'), findsOneWidget);
  });

  testWidgets('Continue watching is one row of even cards (V-03)', (
    tester,
  ) async {
    await pumpHome(tester, [
      for (var i = 0; i < 8; i++)
        videoAt(
          'Film $i',
          position: const Duration(minutes: 10),
          duration: const Duration(minutes: 90),
        ),
    ]);
    final cards = find.byType(RecentVideoCard);
    final sizes = {
      for (final e in cards.evaluate()) tester.getSize(find.byWidget(e.widget)),
    };
    final tops = {
      for (final e in cards.evaluate())
        tester.getTopLeft(find.byWidget(e.widget)).dy,
    };
    expect(sizes, hasLength(1));
    expect(tops, hasLength(1));
    expect(sizes.single.width, greaterThanOrEqualTo(200));
    expect(find.text('80 min left'), findsNothing);
    expect(find.text('1 h 20 min left'), findsWidgets);
  });

  testWidgets('last watched reads Today, Yesterday, then the weekday', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    final now = DateTime(2026, 12, 18, 0, 40);
    expect(
      lastWatchedLabel(context, DateTime(2026, 12, 18, 0, 12), now: now),
      'Today, 12:12 AM',
    );
    expect(
      lastWatchedLabel(context, DateTime(2026, 12, 17, 21), now: now),
      'Yesterday',
    );
    expect(
      lastWatchedLabel(context, DateTime(2026, 12, 14, 22), now: now),
      'Mon',
    );
    expect(lastWatchedLabel(context, DateTime(2026, 11, 2), now: now), 'Nov 2');
    expect(
      lastWatchedLabel(context, DateTime(2025, 11, 2), now: now),
      'Nov 2, 2025',
    );
  });

  testWidgets('clicking a card opens the video in the player', (tester) async {
    final video = videoAt(
      'Arrival',
      position: const Duration(minutes: 5),
      duration: const Duration(hours: 2),
    );
    await pumpHome(tester, [video]);

    await tester.tap(find.text('Arrival').first);
    await tester.pumpAndSettle();

    expect(
      engine.calls.map((c) => c.toString()),
      contains('open([[${video.path}], 0])'),
    );
    expect(find.text('player'), findsOneWidget);
  });

  testWidgets('right-click → Remove from history', (tester) async {
    await pumpHome(tester, [videoAt('Arrival')]);

    await tester.tap(find.text('Arrival'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Show in folder'), findsOneWidget);

    await tester.tap(find.text('Remove from history'));
    await tester.pumpAndSettle();
    expect(recent.removed, ['key-Arrival']);
  });

  group('the video menu (V-05)', () {
    Future<void> openMenu(WidgetTester tester, Finder on) async {
      await tester.tap(on, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
    }

    testWidgets('an unfinished video: resume, start over, watched, '
        'Continue, history, folder and details', (tester) async {
      await pumpHome(tester, [
        videoAt(
          'Arrival',
          position: const Duration(minutes: 30),
          duration: const Duration(hours: 2),
        ),
      ]);

      await openMenu(tester, find.byType(RecentVideoCard));
      for (final label in [
        'Resume from 30:00',
        'Play from the start',
        'Mark as watched',
        'Remove from Continue watching',
        'Remove from history',
        'Show in folder',
        'File details',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Mark as unwatched'), findsNothing);
      expect(find.text('Locate file…'), findsNothing);

      await tester.tap(find.text('Remove from Continue watching'));
      await tester.pumpAndSettle();
      expect(recent.hidden, ['key-Arrival']);

      await openMenu(tester, find.byType(RecentVideoCard));
      await tester.tap(find.text('Mark as watched'));
      await tester.pumpAndSettle();
      expect(recent.watched, {'key-Arrival': true});
    });

    testWidgets('a video taken off Continue stays in History', (tester) async {
      final video = videoAt(
        'Arrival',
        position: const Duration(minutes: 30),
        duration: const Duration(hours: 2),
      );
      await pumpHome(tester, [
        RecentVideo(
          mediaKey: video.mediaKey,
          path: video.path,
          title: video.title,
          position: video.position,
          duration: video.duration,
          completed: false,
          continueHidden: true,
        ),
      ]);

      expect(find.byType(RecentVideoCard), findsNothing);
      expect(find.byType(HistoryRow), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
    });

    testWidgets('Play from the start opens the video', (tester) async {
      final video = videoAt(
        'Arrival',
        position: const Duration(minutes: 30),
        duration: const Duration(hours: 2),
      );
      await pumpHome(tester, [video]);

      await openMenu(tester, find.byType(RecentVideoCard));
      await tester.tap(find.text('Play from the start'));
      await tester.pumpAndSettle();

      expect(
        engine.calls.map((c) => c.toString()),
        contains('open([[${video.path}], 0])'),
      );
    });

    testWidgets('a watched video offers Mark as unwatched', (tester) async {
      await pumpHome(tester, [
        videoAt('Heat', completed: true, duration: const Duration(hours: 2)),
      ]);

      await openMenu(tester, find.byType(HistoryRow));
      expect(find.text('Play'), findsOneWidget);
      expect(find.text('Mark as watched'), findsNothing);
      expect(find.text('Remove from Continue watching'), findsNothing);

      await tester.tap(find.text('Mark as unwatched'));
      await tester.pumpAndSettle();
      expect(recent.watched, {'key-Heat': false});
    });

    testWidgets('a missing video: Locate file opens the same video only', (
      tester,
    ) async {
      await pumpHome(tester, [videoAt('Moved', missing: true)]);

      await openMenu(tester, find.byType(HistoryRow));
      expect(find.text('Show in folder'), findsNothing);
      expect(find.text('Play'), findsNothing);

      // A different video is turned down.
      final other = File('${dir.path}/Other.mkv')..writeAsStringSync('x');
      picker.result = [other.path];
      await tester.tap(find.text('Locate file…'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.text(
          'That file isn’t Moved. Pick the moved copy of the same video.',
        ),
        findsOneWidget,
      );
      expect(engine.calls, isEmpty);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      // The same video, found elsewhere, opens from there.
      final moved = Directory('${dir.path}/new')..createSync();
      final found = File('${moved.path}/Moved.mkv')..writeAsStringSync('x');
      picker.result = [found.path];
      await openMenu(tester, find.byType(HistoryRow));
      await tester.tap(find.text('Locate file…'));
      await tester.pumpAndSettle();
      expect(
        engine.calls.map((c) => c.toString()),
        contains('open([[${found.path}], 0])'),
      );
    });

    testWidgets('File details shows where it is, size, length and progress', (
      tester,
    ) async {
      final video = videoAt(
        'Arrival',
        position: const Duration(minutes: 30),
        duration: const Duration(minutes: 117),
      );
      await pumpHome(tester, [
        RecentVideo(
          mediaKey: video.mediaKey,
          path: video.path,
          title: video.title,
          position: video.position,
          duration: video.duration,
          completed: false,
          size: 1610612736,
        ),
      ]);

      await openMenu(tester, find.byType(HistoryRow));
      await tester.tap(find.text('File details'));
      await tester.pumpAndSettle();

      final details = find.byKey(const Key('video-details'));
      expect(details, findsOneWidget);
      for (final text in [video.path, '1.5 GB', '1 h 57 min', '26%']) {
        expect(
          find.descendant(of: details, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      await tester.tap(find.byKey(const Key('video-details-close')));
      await tester.pumpAndSettle();
      expect(details, findsNothing);
    });
  });

  testWidgets('right-click → Show in folder, and a toast when it fails', (
    tester,
  ) async {
    final video = videoAt('Arrival');
    await pumpHome(tester, [video]);

    await tester.tap(find.text('Arrival'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show in folder'));
    await tester.pumpAndSettle();
    expect(files.revealed, [video.path]);
    expect(find.text("The folder couldn't be opened."), findsNothing);

    files.works = false;
    await tester.tap(find.text('Arrival'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show in folder'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text("The folder couldn't be opened."), findsOneWidget);
  });

  testWidgets('a missing file says so instead of opening', (tester) async {
    final video = videoAt('Gone');
    File(video.path).deleteSync();
    await pumpHome(tester, [video]);

    await tester.tap(find.text('Gone'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text("That file can't be found."), findsOneWidget);
    expect(engine.calls, isEmpty);
  });

  testWidgets('a card for a moved file is marked and offers Remove (P8-06)', (
    tester,
  ) async {
    await pumpHome(tester, [videoAt('Moved', missing: true)]);

    expect(find.text('File not found'), findsOneWidget);
    await tester.tap(find.text('Moved'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Moved was moved or deleted.'), findsOneWidget);
    expect(engine.calls, isEmpty);

    // Let the toast finish fading in before pressing its action.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(recent.removed, ['key-Moved']);
  });

  test('isMissingFile checks local files only', () {
    final here = File('${dir.path}/here.mkv')..writeAsStringSync('x');
    expect(isMissingFile(here.path), isFalse);
    expect(isMissingFile(here.uri.toString()), isFalse);
    expect(isMissingFile('${dir.path}/gone.mkv'), isTrue);
    expect(isMissingFile(Uri.file('${dir.path}/gone.mkv').toString()), isTrue);
    expect(isMissingFile('https://example.com/a.mp4'), isFalse);
  });

  test('progress and resume point of a recent video', () {
    const half = RecentVideo(
      mediaKey: 'k',
      path: '/a.mkv',
      title: 'a',
      position: Duration(minutes: 30),
      duration: Duration(hours: 1),
      completed: false,
    );
    expect(half.progress, 0.5);
    expect(half.resumeAt, const Duration(minutes: 30));

    const unknown = RecentVideo(
      mediaKey: 'k',
      path: '/a.mkv',
      title: 'a',
      position: Duration.zero,
      duration: Duration.zero,
      completed: false,
    );
    expect(unknown.progress, 0);
    expect(unknown.resumeAt, isNull);
  });
}
