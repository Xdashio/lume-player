import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/detail_pages.dart';
import 'package:lume/features/music_library/presentation/library_cards.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/open_files/data/file_picker.dart';
import 'package:lume/features/playlists/presentation/playlist_page.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/library_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

import 'support/music_seed.dart';

/// Records what the music screens ask to play.
class RecordingMusic extends MusicPlaybackController {
  final played = <({List<String> titles, int index, bool shuffle})>[];
  int toggles = 0;

  @override
  MusicPlayback build() => const MusicPlayback();

  @override
  Future<void> play(
    List<Track> tracks, {
    int index = 0,
    bool shuffle = false,
    math.Random? random,
  }) async {
    played.add((
      titles: [for (final t in tracks) t.title],
      index: index,
      shuffle: shuffle,
    ));
  }

  @override
  Future<void> toggle() async => toggles++;

  /// "next Title" or "end Title", per song menu choice.
  final queued = <String>[];

  @override
  Future<void> playNext(List<Track> tracks) async =>
      queued.addAll([for (final t in tracks) 'next ${t.title}']);

  @override
  Future<void> addToQueue(List<Track> tracks) async =>
      queued.addAll([for (final t in tracks) 'end ${t.title}']);

  /// Shows [tracks] as playing at [index].
  void show(List<Track> tracks, int index, {bool playing = true}) =>
      state = MusicPlayback(
        tracks: tracks,
        index: index,
        loaded: true,
        playing: playing,
      );
}

class FolderPicker implements FilePicker {
  String? folder;
  int calls = 0;

  /// The .m3u import/export dialogs: what they hand back, and what
  /// they were asked for (P6-04).
  String? playlist;
  int playlistCalls = 0;
  String? savedPath;
  String? suggestedName;

  @override
  Future<String?> pickFolder() async {
    calls++;
    return folder;
  }

  @override
  Future<List<String>> pickVideos({required String label}) async => const [];

  @override
  Future<List<String>> pickSubtitles({required String label}) async => const [];

  @override
  Future<String?> pickPlaylistFile({required String label}) async {
    playlistCalls++;
    return playlist;
  }

  @override
  Future<String?> savePlaylistFile({required String suggestedName}) async {
    this.suggestedName = suggestedName;
    return savedPath;
  }
}

/// Long enough for a small real file read to finish.
const _io = Duration(milliseconds: 100);

void main() {
  late RecordingMusic music;
  late AppDatabase db;
  late Directory dir;
  late FolderPicker picker;
  late GoRouter router;
  late LibraryService library;

  setUp(() {
    music = RecordingMusic();
    db = AppDatabase.forTesting();
    dir = Directory.systemTemp.createTempSync('lume_music_');
    picker = FolderPicker();
    library = LibraryService(db);
    router = GoRouter(
      initialLocation: '/music',
      routes: [
        GoRoute(
          path: '/music',
          builder: (_, _) => const MusicScreen(),
          routes: [
            GoRoute(
              path: 'album/:id',
              builder: (_, state) =>
                  AlbumPage(albumId: int.parse(state.pathParameters['id']!)),
            ),
            GoRoute(
              path: 'artist/:id',
              builder: (_, state) =>
                  ArtistPage(artistId: int.parse(state.pathParameters['id']!)),
            ),
            GoRoute(
              path: 'playlist/:id',
              builder: (_, state) => PlaylistPage(
                playlistId: int.parse(state.pathParameters['id']!),
              ),
            ),
          ],
        ),
      ],
    );
  });

  tearDown(() {
    router.dispose();
    dir.deleteSync(recursive: true);
  });

  /// Drift cancels its watch queries on a zero-length timer and closes
  /// on real I/O: take the tree down and close inside the test.
  void musicTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    });
  }

  Future<void> pump(
    WidgetTester tester, {
    Stream<ScanProgress>? progress,
  }) async {
    tester.view
      ..physicalSize = const Size(1280, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(library),
          filePickerProvider.overrideWithValue(picker),
          coverArtDirProvider.overrideWith((ref) async => dir.path),
          musicPlaybackProvider.overrideWith(() => music),
          if (progress != null)
            libraryScanProgressProvider.overrideWith((ref) => progress),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: lumeTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// What the sidebar does for Albums, Artists or Playlists (D-04).
  Future<void> openSection(WidgetTester tester, int index) async {
    ProviderScope.containerOf(tester.element(find.byType(MusicScreen)))
        .read(musicTabProvider.notifier)
        .select(index);
    await tester.pumpAndSettle();
  }

  List<String> songTitles(WidgetTester tester) => [
    for (final row in tester.widgetList<TrackRow>(find.byType(TrackRow)))
      row.track.title,
  ];

  musicTest('with no folders it asks for the music folder', (tester) async {
    await pump(tester);

    expect(find.text('Add your music folder'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Add folder'), findsOneWidget);
    expect(find.text('Songs'), findsNothing);
  });

  musicTest('Add folder watches the picked folder and shows the tabs', (
    tester,
  ) async {
    picker.folder = dir.path;
    await pump(tester);

    await tester.tap(find.text('Add folder'));
    await tester.runAsync(() async {
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
      await library.scanAll();
    });
    await tester.pumpAndSettle();
    final folders = await tester.runAsync(db.libraryDao.listFolders);

    expect(picker.calls, 1);
    expect(folders!.single.path, dir.path);
    expect(find.text('Add your music folder'), findsNothing);
    expect(find.text('Songs'), findsOneWidget);
    expect(find.text('No songs found in your music folders.'), findsOneWidget);
  });

  musicTest('a cancelled pick changes nothing', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Add folder'));
    await tester.pumpAndSettle();

    expect(picker.calls, 1);
    expect(find.text('Add your music folder'), findsOneWidget);
  });

  musicTest('the header shows scan progress', (tester) async {
    await seedLibrary(db);
    await pump(
      tester,
      progress: Stream.value(
        const ScanProgress(running: true, scanned: 1240, total: 5800),
      ),
    );

    expect(find.text('Scanning 1,240 / 5,800'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  musicTest('Songs lists every song and sorts by a heading', (tester) async {
    await seedLibrary(db);
    await pump(tester);

    expect(songTitles(tester), [
      'Amber',
      'Blue Hour',
      'Coastline',
      'Driftwood',
      'echo',
    ]);
    expect(find.text('1:35'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Title'));
    await tester.pumpAndSettle();
    expect(songTitles(tester).first, 'echo');

    await tester.tap(find.bySemanticsLabel('Duration'));
    await tester.pumpAndSettle();
    expect(songTitles(tester).first, 'echo');
    expect(songTitles(tester).last, 'Coastline');
  });

  musicTest('View options sorts by date added', (tester) async {
    await seedLibrary(db);
    await pump(tester);

    await tester.tap(find.byTooltip('View options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Date added').last);
    await tester.pumpAndSettle();

    expect(songTitles(tester).first, 'echo', reason: 'newest first');
  });

  musicTest('Songs has Play and Shuffle, the count and the length, and no '
      'Add folder (UX-06)', (tester) async {
    await seedLibrary(db);
    await pump(tester);

    expect(find.text('Add folder'), findsNothing);
    expect(find.text('5 songs · 13 min'), findsOneWidget);

    await tester.tap(find.byKey(const Key('songs-play-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-shuffle')));
    await tester.pumpAndSettle();

    expect(music.played, hasLength(2));
    expect(music.played.first.titles, songTitles(tester));
    expect(music.played.first.shuffle, isFalse);
    expect(music.played.last.shuffle, isTrue);
  });

  musicTest('Albums shows the count and sorts by the picked order', (
    tester,
  ) async {
    await seedLibrary(db);
    await pump(tester);
    await openSection(tester, 1);

    List<String> albums() => [
      for (final card in tester.widgetList<AlbumCard>(find.byType(AlbumCard)))
        card.album.title,
    ];
    expect(find.text('3 albums'), findsOneWidget);
    expect(albums(), ['Night Lines', 'Second Light', 'Tides']);

    await tester.tap(find.byKey(const Key('albums-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recently added').last);
    await tester.pumpAndSettle();

    expect(albums().first, 'Tides', reason: 'newest songs first');
  });

  musicTest('an album card plays the album from its hover button', (
    tester,
  ) async {
    await seedLibrary(db);
    await pump(tester);
    await openSection(tester, 1);
    expect(find.byKey(const Key('album-card-play')), findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Night Lines')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('album-card-play')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(music.played.single.titles, ['Blue Hour', 'Amber']);
  });

  musicTest('Albums opens an album page with its songs in order', (
    tester,
  ) async {
    await seedLibrary(db);
    await pump(tester);

    await openSection(tester, 1);
    await tester.pumpAndSettle();
    expect(find.byType(AlbumCard), findsNWidgets(3));

    await tester.tap(find.text('Night Lines'));
    await tester.pumpAndSettle();

    expect(find.byType(AlbumPage), findsOneWidget);
    expect(find.text('2021 · 2 songs · 4:35'), findsOneWidget);
    expect(songTitles(tester), ['Blue Hour', 'Amber']);
    final play = tester.widget<ButtonStyleButton>(
      find.ancestor(of: find.text('Play'), matching: find.byType(FilledButton)),
    );
    expect(play.onPressed, isNotNull);

    // The shell's toolbar leads back (D-05); here the router stands in.
    router.go('/music');
    await tester.pumpAndSettle();
    expect(find.byType(AlbumCard), findsNWidgets(3), reason: 'same tab');
  });

  musicTest('Artists opens an artist page with albums and songs', (
    tester,
  ) async {
    await seedLibrary(db);
    await pump(tester);

    await openSection(tester, 2);
    await tester.pumpAndSettle();
    expect(find.byType(ArtistCard), findsNWidgets(2));

    await tester.tap(find.text('Ada North'));
    await tester.pumpAndSettle();

    expect(find.byType(ArtistPage), findsOneWidget);
    expect(find.text('2 albums · 3 songs'), findsOneWidget);
    expect(find.byType(AlbumCard), findsNWidgets(2));
    expect(find.byType(TrackRow), findsNWidgets(3));
  });

  musicTest('a song right-click menu goes to its album', (tester) async {
    await seedLibrary(db);
    await pump(tester);

    await tester.tap(
      find.widgetWithText(TrackRow, 'Driftwood'),
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();

    for (final item in [
      'Play next',
      'Add to queue',
      'Add to playlist',
      'Go to album',
      'Go to artist',
      'Show in folder',
    ]) {
      expect(find.textContaining(item), findsOneWidget, reason: item);
    }

    await tester.tap(find.text('Go to album'));
    await tester.pumpAndSettle();
    expect(find.byType(AlbumPage), findsOneWidget);
    expect(songTitles(tester), ['Driftwood', 'echo']);
  });

  musicTest('Play next and Add to queue in the song menu queue the song', (
    tester,
  ) async {
    await seedLibrary(db);
    await pump(tester);
    final songs = await tester.runAsync(db.libraryDao.listTracks);
    music.show(songs!, 0);
    await tester.pumpAndSettle();

    Future<void> choose(String song, String item) async {
      await tester.tap(
        find.widgetWithText(TrackRow, song),
        buttons: kSecondaryButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      // The item runs once the menu has closed, a frame later; a newer
      // toast replaces the one showing once it has slid away.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    await choose('Driftwood', 'Play next');
    expect(find.text('Driftwood plays next'), findsOneWidget);
    await choose('echo', 'Add to queue');
    expect(find.text('Added echo to the queue'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(music.queued, ['next Driftwood', 'end echo']);
  });

  musicTest('the More button on a hovered song opens the same menu', (
    tester,
  ) async {
    await seedLibrary(db);
    await pump(tester);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(
      tester.getCenter(find.widgetWithText(TrackRow, 'Amber')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go to artist'));
    await tester.pumpAndSettle();

    expect(find.byType(ArtistPage), findsOneWidget);
    expect(find.text('Ada North'), findsWidgets);
  });

  musicTest('an album that left the library says so', (tester) async {
    await seedLibrary(db);
    await pump(tester);

    router.go('/music/album/999');
    await tester.pumpAndSettle();

    expect(
      find.text('This album is no longer in your library.'),
      findsOneWidget,
    );
  });

  group('playlists', () {
    Future<void> openTab(WidgetTester tester) async {
      await openSection(tester, 3);
      await tester.pumpAndSettle();
    }

    Future<int> seedPlaylist(String name, List<String> titles) async {
      final songs = {
        for (final t in await db.libraryDao.listTracks()) t.title: t,
      };
      final dao = db.playlistDao;
      final id = await dao.createPlaylist(name, DateTime(2026));
      await dao.addTracks(id, [
        for (final t in titles) songs[t]!.id,
      ], DateTime(2026));
      return id;
    }

    musicTest('New playlist makes one and lists it', (tester) async {
      await seedLibrary(db);
      await pump(tester);
      await openTab(tester);
      expect(find.text('No playlists yet'), findsOneWidget);

      await tester.tap(find.text('New playlist'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        '  Road trip ',
      );
      await tester.pump();
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(find.text('Road trip'), findsOneWidget);
      expect(find.text('0 songs · 0:00'), findsOneWidget);
      final saved = await tester.runAsync(db.playlistDao.listPlaylists);
      expect([for (final p in saved!) p.name], ['Road trip']);
    });

    musicTest('Import .m3u reads the picked file into a playlist', (
      tester,
    ) async {
      await seedLibrary(db, folder: dir.path);
      final songs = await tester.runAsync(db.libraryDao.listTracks);
      final file = File('${dir.path}/Evening.m3u')
        ..writeAsStringSync(
          '#EXTM3U\n${songs!.first.path.substring(dir.path.length + 1)}\n'
          'gone.mp3\n',
        );
      picker.playlist = file.path;
      await pump(tester);
      await openTab(tester);

      await tester.tap(find.text('Import .m3u'));
      // Reading the file is real I/O: let it finish between frames.
      for (var i = 0; i < 5; i++) {
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(_io));
      }
      await tester.pumpAndSettle();

      expect(picker.playlistCalls, 1);
      expect(find.text('Evening'), findsOneWidget);
      expect(
        find.text('Imported Evening · 1 added · 1 skipped'),
        findsOneWidget,
      );
    });

    musicTest('a playlist page plays its songs in order and can take one '
        'out', (tester) async {
      await seedLibrary(db);
      final id = await seedPlaylist('Mix', ['echo', 'Amber', 'Coastline']);
      await pump(tester);
      await openTab(tester);

      await tester.tap(find.text('Mix'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaylistPage), findsOneWidget);
      expect(find.text('3 songs · 6:35'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Play'));
      await tester.pumpAndSettle();
      expect(music.played.single.titles, ['echo', 'Amber', 'Coastline']);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.text('Amber')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove from playlist'));
      await tester.pumpAndSettle();

      expect(find.text('Amber'), findsNothing);
      final left = await tester.runAsync(
        () => db.playlistDao.playlistTracks(id),
      );
      expect([for (final i in left!) i.track.title], ['echo', 'Coastline']);
    });

    musicTest('a playlist page names itself and labels its columns (UX-09)', (
      tester,
    ) async {
      await seedLibrary(db);
      await seedPlaylist('Mix', ['echo']);
      await pump(tester);
      await openTab(tester);
      await tester.tap(find.text('Mix'));
      await tester.pumpAndSettle();

      expect(find.text('Playlist'), findsOneWidget);
      expect(find.byKey(const Key('playlist-columns')), findsOneWidget);
      expect(find.byKey(const Key('playlist-finder')), findsNothing);
    });

    musicTest('an empty playlist finds songs and adds them (UX-09)', (
      tester,
    ) async {
      await seedLibrary(db);
      final id = await seedPlaylist('Empty', []);
      await pump(tester);
      await openTab(tester);
      await tester.tap(find.text('Empty'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('playlist-columns')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('playlist-finder-field')),
        'amb',
      );
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(_io));
        await tester.pump(LumeMotion.searchDebounce);
      }
      await tester.pumpAndSettle();
      final amber = (await tester.runAsync(db.libraryDao.listTracks))!
          .firstWhere((t) => t.title == 'Amber');
      await tester.tap(find.byKey(ValueKey('add-${amber.id}')));
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(_io));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      final now = await tester.runAsync(
        () => db.playlistDao.playlistTracks(id),
      );
      expect([for (final i in now!) i.track.title], ['Amber']);
      // The finder stays open while the list was empty when it opened.
      expect(find.byKey(const Key('playlist-finder')), findsOneWidget);
      expect(find.text('Added'), findsOneWidget);
    });

    musicTest('the song menu adds a song to a playlist', (tester) async {
      await seedLibrary(db);
      final id = await seedPlaylist('Mix', ['echo']);
      await pump(tester);

      await tester.tap(
        find.widgetWithText(TrackRow, 'Driftwood'),
        buttons: kSecondaryButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to playlist'));
      await tester.pumpAndSettle();
      expect(find.text('New playlist…'), findsOneWidget);
      await tester.tap(find.text('Mix'));
      await tester.pumpAndSettle();

      expect(find.text('Added Driftwood to Mix'), findsOneWidget);
      final items = await tester.runAsync(
        () => db.playlistDao.playlistTracks(id),
      );
      expect([for (final i in items!) i.track.title], ['echo', 'Driftwood']);
    });

    musicTest('the song menu can make a new playlist for the song', (
      tester,
    ) async {
      await seedLibrary(db);
      await pump(tester);

      await tester.tap(
        find.widgetWithText(TrackRow, 'Amber'),
        buttons: kSecondaryButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to playlist'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New playlist…'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Fresh',
      );
      await tester.pump();
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      final saved = await tester.runAsync(db.playlistDao.listPlaylists);
      final items = await tester.runAsync(
        () => db.playlistDao.playlistTracks(saved!.single.id),
      );
      expect(saved!.single.name, 'Fresh');
      expect([for (final i in items!) i.track.title], ['Amber']);
    });
  });

  group('playback', () {
    Future<void> hover(WidgetTester tester, String title) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(
        tester.getCenter(find.widgetWithText(TrackRow, title)),
      );
      await tester.pumpAndSettle();
    }

    musicTest('the play button on a hovered song plays the list from '
        'it', (tester) async {
      await seedLibrary(db);
      await pump(tester);
      final titles = songTitles(tester);

      await hover(tester, 'Coastline');
      await tester.tap(find.byTooltip('Play'));
      await tester.pump();

      expect(music.played.single.titles, titles);
      expect(music.played.single.index, titles.indexOf('Coastline'));
      expect(music.played.single.shuffle, isFalse);
    });

    musicTest('a double-click on a song plays the list from it; one click '
        'only picks it', (tester) async {
      await seedLibrary(db);
      await pump(tester);
      final titles = songTitles(tester);
      final row = find.widgetWithText(TrackRow, 'Coastline');

      await tester.tap(row);
      await tester.pump(kDoubleTapTimeout * 2);
      expect(music.played, isEmpty);

      await tester.tap(row);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(row);
      await tester.pump(kDoubleTapTimeout * 2);

      expect(music.played.single.titles, titles);
      expect(music.played.single.index, titles.indexOf('Coastline'));
    });

    musicTest('Ctrl-click picks more songs and the song menu acts on '
        'all of them', (tester) async {
      await seedLibrary(db);
      await pump(tester);

      await tester.tap(find.widgetWithText(TrackRow, 'Amber'));
      await tester.pump(kDoubleTapTimeout * 2);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.tap(find.widgetWithText(TrackRow, 'Coastline'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump(kDoubleTapTimeout * 2);
      await tester.tap(
        find.widgetWithText(TrackRow, 'Coastline'),
        buttons: kSecondaryButton,
      );
      await tester.pumpAndSettle();

      expect(find.text('Go to album'), findsNothing);
      await tester.tap(find.text('Add to queue'));
      await tester.pumpAndSettle();
      expect(music.queued.toSet(), {'end Amber', 'end Coastline'});

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.tap(
        find.widgetWithText(TrackRow, 'Amber'),
        buttons: kSecondaryButton,
      );
      await tester.pumpAndSettle();
      expect(find.text('Go to album'), findsOneWidget);
    });

    musicTest("an album's Play and Shuffle play its songs", (tester) async {
      await seedLibrary(db);
      await pump(tester);
      await openSection(tester, 1);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Night Lines'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Play'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Shuffle'));
      await tester.pump();

      expect(
        music.played.map((p) => (p.titles.join(', '), p.index, p.shuffle)),
        [('Blue Hour, Amber', 0, false), ('Blue Hour, Amber', 0, true)],
      );
    });

    musicTest('the playing song shows in accent, and its button '
        'pauses', (tester) async {
      await seedLibrary(db);
      await pump(tester);
      final songs = await tester.runAsync(db.libraryDao.listTracks);
      final amber = songs!.indexWhere((t) => t.title == 'Amber');
      music.show(songs, amber);
      await tester.pumpAndSettle();

      final title = tester.widget<Text>(
        find.descendant(
          of: find.widgetWithText(TrackRow, 'Amber'),
          matching: find.text('Amber'),
        ),
      );
      expect(title.style?.color, LumeColors.accent);
      expect(
        find.descendant(
          of: find.widgetWithText(TrackRow, 'Amber'),
          matching: find.byIcon(LumeIcons.audioLines),
        ),
        findsOneWidget,
      );

      await hover(tester, 'Amber');
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      expect(music.toggles, 1);
      expect(music.played, isEmpty);
    });
    musicTest('a paused song shows its number in accent, not a pause '
        'icon', (tester) async {
      await seedLibrary(db);
      await pump(tester);
      final songs = await tester.runAsync(db.libraryDao.listTracks);
      final amber = songs!.indexWhere((t) => t.title == 'Amber');
      music.show(songs, amber, playing: false);
      await tester.pumpAndSettle();

      final row = find.widgetWithText(TrackRow, 'Amber');
      expect(
        find.descendant(of: row, matching: find.byIcon(LumeIcons.pause)),
        findsNothing,
      );
      final numbers = tester
          .widgetList<Text>(
            find.descendant(of: row, matching: find.byType(Text)),
          )
          .where((t) => int.tryParse(t.data ?? '') != null);
      expect(numbers.single.style?.color, LumeColors.accent);
    });
  });
}
