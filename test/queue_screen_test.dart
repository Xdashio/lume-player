import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/queue/presentation/queue_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

Track song(int id, String title, String artist, String album) => Track(
  id: id,
  path: '/music/$title.mp3',
  folderId: 1,
  mtime: 1,
  title: title,
  artist: artist,
  albumArtist: artist,
  album: album,
  albumId: 1,
  artistId: 1,
  durationMs: 180000,
  hasEmbeddedLyrics: false,
  playCount: 0,
);

/// Keeps the queue in memory and records what the screen asks for.
class RecordingQueue extends MusicPlaybackController {
  RecordingQueue(this.initial);

  final MusicPlayback initial;
  final asked = <String>[];

  @override
  MusicPlayback build() => initial;

  @override
  Future<void> move(int from, int to) async {
    asked.add('move $from $to');
    final tracks = [...state.tracks];
    tracks.insert(to, tracks.removeAt(from));
    state = state.copyWith(tracks: tracks);
  }

  @override
  Future<void> remove(int index) async => asked.add('remove $index');

  @override
  Future<void> playAt(int index) async => asked.add('play $index');

  @override
  Future<void> clear() async => asked.add('clear');

  @override
  Future<void> undoClear() async => asked.add('undo clear');

  @override
  Future<void> toggleShuffle({math.Random? random}) async {
    asked.add('shuffle');
    state = state.copyWith(shuffle: !state.shuffle);
  }

  @override
  Future<void> cycleRepeat() async {
    asked.add('repeat');
    state = state.copyWith(
      repeat: QueueRepeat.values[(state.repeat.index + 1) % 3],
    );
  }

  @override
  Future<void> toggle() async => asked.add('toggle');
}

/// The player a minute into the song, for the time left.
class MinuteIn extends PlayerController {
  @override
  PlayerState build() => const PlayerState(position: Duration(minutes: 1));
}

/// Makes playlists in memory and records what it was asked.
class RecordingPlaylists extends PlaylistActions {
  final asked = <String>[];

  @override
  void build() {}

  @override
  Future<Result<int, LumeError>> create(String name) async {
    asked.add('create $name');
    return const Result.success(7);
  }

  @override
  Future<Result<List<int>, LumeError>> addTracks(
    int id,
    List<int> trackIds,
  ) async {
    asked.add('add $id $trackIds');
    return Result.success([for (final t in trackIds) t * 10]);
  }
}

void main() {
  final songs = [
    song(1, 'Blue Hour', 'Ada North', 'Night Lines'),
    song(2, 'Amber', 'Ada North', 'Night Lines'),
    song(3, 'Coastline', 'Ada North', 'Second Light'),
    song(4, 'Driftwood', 'Bo Lake', 'Tides'),
    song(5, 'echo', 'Bo Lake', 'Tides'),
  ];

  late RecordingPlaylists playlists;

  Future<RecordingQueue> pump(WidgetTester tester, MusicPlayback music) async {
    playlists = RecordingPlaylists();
    tester.view
      ..physicalSize = const Size(1280, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final queue = RecordingQueue(music);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          musicPlaybackProvider.overrideWith(() => queue),
          playerControllerProvider.overrideWith(MinuteIn.new),
          playlistActionsProvider.overrideWith(() => playlists),
        ],
        child: MaterialApp(
          theme: lumeTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const QueueScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return queue;
  }

  testWidgets('an empty queue says how to fill it', (tester) async {
    await pump(tester, const MusicPlayback());
    expect(find.text('Nothing in the queue'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Clear'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Clear'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('shows the song playing now, then the songs up next', (
    tester,
  ) async {
    await pump(
      tester,
      MusicPlayback(tracks: songs, index: 1, loaded: true, playing: true),
    );

    expect(find.text('Playing'), findsOneWidget);
    expect(find.text('Up next'), findsOneWidget);
    // Two minutes of Amber and three songs of three minutes (UX-07).
    expect(find.text('3 songs · 11 min left'), findsOneWidget);
    // Amber plays; Blue Hour has played and isn't listed.
    expect(find.text('Amber'), findsOneWidget);
    expect(find.text('Blue Hour'), findsNothing);
    for (final title in ['Coastline', 'Driftwood', 'echo']) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.byIcon(LumeIcons.audioLines), findsOneWidget);
    expect(find.byIcon(LumeIcons.gripVertical), findsNWidgets(3));
  });

  testWidgets('tapping a song plays it; hovering shows Remove', (tester) async {
    final queue = await pump(
      tester,
      MusicPlayback(tracks: songs, index: 1, loaded: true, playing: true),
    );

    await tester.tap(find.text('Driftwood'));
    await tester.pump();
    expect(queue.asked, ['play 3']);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('echo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove from queue'));
    await tester.pump();
    expect(queue.asked.last, 'remove 4');

    await tester.tap(find.text('Amber'));
    await tester.pump();
    expect(queue.asked.last, 'toggle');
  });

  testWidgets('dragging a song by its handle moves it in the queue', (
    tester,
  ) async {
    final queue = await pump(
      tester,
      MusicPlayback(tracks: songs, index: 1, loaded: true),
    );

    final handle = find.byIcon(LumeIcons.gripVertical).last; // echo
    final start = tester.getCenter(handle);
    final target = tester.getTopLeft(find.text('Coastline'));
    final drag = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 100));
    final step = (target.dy - start.dy - 4) / 10;
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(Offset(0, step));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 300));
    await drag.up();
    await tester.pumpAndSettle();

    expect(queue.asked, ['move 4 2']);
  });

  testWidgets('shuffle, repeat and clear', (tester) async {
    final queue = await pump(
      tester,
      MusicPlayback(tracks: songs, index: 0, loaded: true),
    );

    await tester.tap(find.byTooltip('Shuffle is off'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Shuffle is on'), findsOneWidget);

    await tester.tap(find.byTooltip('Repeat is off'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Repeating the queue'), findsOneWidget);
    await tester.tap(find.byTooltip('Repeating the queue'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Repeating this song'), findsOneWidget);
    expect(find.byIcon(LumeIcons.repeat1), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Clear'));
    await tester.pumpAndSettle();
    expect(queue.asked, ['shuffle', 'repeat', 'repeat', 'clear']);
    // The toast offers Undo.
    expect(find.text('Queue cleared'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Undo'));
    await tester.pump();
    expect(queue.asked.last, 'undo clear');
  });

  testWidgets('with nothing after the current song it says so', (tester) async {
    await pump(
      tester,
      MusicPlayback(tracks: songs.take(1).toList(), index: 0, loaded: true),
    );
    expect(find.text('Nothing after this song.'), findsOneWidget);
  });

  test('time left counts the rest of this song and every song up next', () {
    final music = MusicPlayback(tracks: songs, index: 2, loaded: true);
    // 2 of 3 minutes left of Coastline, then Driftwood and echo.
    expect(
      queueTimeLeft(music, const Duration(minutes: 1)),
      const Duration(minutes: 8),
    );
    expect(queueTimeLeft(const MusicPlayback(), Duration.zero), Duration.zero);
  });

  testWidgets('each queued song shows its cover', (tester) async {
    await pump(tester, MusicPlayback(tracks: songs, index: 1, loaded: true));
    // Amber playing and three up next.
    expect(find.byType(AlbumArt), findsNWidgets(4));
  });

  testWidgets('Save as playlist keeps this song and the ones up next', (
    tester,
  ) async {
    await pump(tester, MusicPlayback(tracks: songs, index: 2, loaded: true));
    await tester.tap(find.text('Save as playlist'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Evening',
    );
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(playlists.asked, ['create Evening', 'add 7 [3, 4, 5]']);
    expect(find.text('Added 3 songs to Evening'), findsOneWidget);
  });

  testWidgets('Save as playlist waits for a song', (tester) async {
    await pump(tester, const MusicPlayback());
    final save = find.ancestor(
      of: find.text('Save as playlist'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    expect(tester.widget<ButtonStyleButton>(save.first).onPressed, isNull);
  });
}
