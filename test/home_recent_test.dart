import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/data/file_manager.dart';
import 'package:lume/features/home/presentation/history_list.dart';
import 'package:lume/features/home/presentation/home_screen.dart';
import 'package:lume/features/home/presentation/recent_videos.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:material_ui/material_ui.dart';

class FakeRecent extends RecentController {
  FakeRecent(this.videos);

  final List<RecentVideo> videos;
  final removed = <String>[];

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

  testWidgets('right-click → Remove from recent', (tester) async {
    await pumpHome(tester, [videoAt('Arrival')]);

    await tester.tap(find.text('Arrival'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Show in folder'), findsOneWidget);

    await tester.tap(find.text('Remove from recent'));
    await tester.pumpAndSettle();
    expect(recent.removed, ['key-Arrival']);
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
