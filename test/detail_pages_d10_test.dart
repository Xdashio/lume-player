import 'package:drift/drift.dart' show Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/core/shell/nav_toolbar.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/detail_pages.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/l10n/generated/app_localizations_en.dart';
import 'package:lume/services/art_palette.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/library_service.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

import 'support/music_seed.dart';

Track _track(
  int id, {
  String codec = 'FLAC',
  int? sampleRate = 96000,
  int? bitrate,
  int playCount = 0,
}) => Track(
  id: id,
  path: '/m/$id.flac',
  folderId: 1,
  mtime: 1,
  title: 'T$id',
  artist: 'A',
  albumArtist: 'A',
  album: 'B',
  albumId: 1,
  artistId: 1,
  durationMs: 1000,
  codec: codec,
  sampleRate: sampleRate,
  bitrate: bitrate,
  hasEmbeddedLyrics: false,
  playCount: playCount,
);

void main() {
  final l10n = AppLocalizationsEn();

  group('albumFormat', () {
    test('lossless shows the sample rate', () {
      expect(albumFormat([_track(1), _track(2)], l10n), 'FLAC · 96 kHz');
      expect(
        albumFormat([_track(1, sampleRate: 44100)], l10n),
        'FLAC · 44.1 kHz',
      );
    });

    test('lossy shows the bitrate', () {
      expect(
        albumFormat([_track(1, codec: 'MP3', bitrate: 320000)], l10n),
        'MP3 · 320 kbps',
      );
    });

    test('mixed files or no tags say nothing more than they know', () {
      expect(albumFormat([_track(1), _track(2, codec: 'MP3')], l10n), isNull);
      expect(
        albumFormat([_track(1), _track(2, sampleRate: 48000)], l10n),
        'FLAC',
      );
      expect(albumFormat(const [], l10n), isNull);
    });
  });

  test('most played: played songs only, most first, ties in order', () {
    final list = mostPlayedTracks([
      _track(1, playCount: 1),
      _track(2),
      _track(3, playCount: 4),
      _track(4, playCount: 1),
    ]);
    expect([for (final t in list) t.id], [3, 1, 4]);
  });

  group('album and artist pages', () {
    late AppDatabase db;
    late GoRouter router;

    setUp(() => db = AppDatabase.forTesting());

    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }

    Future<int> idOf(WidgetTester tester, String sql, String name) async {
      final row = await tester.runAsync(
        () => db
            .customSelect(sql, variables: [Variable.withString(name)])
            .getSingle(),
      );
      return row!.read<int>('id');
    }

    Future<void> open(
      WidgetTester tester,
      String Function(int) at, {
      required String sql,
      required String name,
      Size size = const Size(1280, 800),
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => seedLibrary(db));
      await tester.runAsync(() async {
        // Night Lines on two discs; Coastline played most.
        await db.customStatement(
          "UPDATE tracks SET disc_no = 1 WHERE title = 'Blue Hour'",
        );
        await db.customStatement(
          "UPDATE tracks SET disc_no = 2 WHERE title = 'Amber'",
        );
        await db.customStatement(
          "UPDATE tracks SET play_count = 3 WHERE title = 'Coastline'",
        );
        await db.customStatement(
          "UPDATE albums SET art_hash = 'night' WHERE title = 'Night Lines'",
        );
      });
      final id = await idOf(tester, sql, name);
      router = createRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            playerEngineProvider.overrideWithValue(FakeEngine()),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            artPaletteProvider.overrideWith(
              (ref, hash) async => const ArtPalette(
                base: Color(0xFF6D28D9),
                vivid: Color(0xFF6D28D9),
              ),
            ),
          ],
          child: LumeApp(router: router),
        ),
      );
      await settle(tester);
      router.go(at(id));
      await settle(tester);
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    }

    const albumSql = 'SELECT id FROM albums WHERE title = ?';
    const artistSql = 'SELECT id FROM artists WHERE name = ?';

    testWidgets('a wide album page splits: art left, songs right', (
      tester,
    ) async {
      await open(
        tester,
        (id) => '/music/album/$id',
        sql: albumSql,
        name: 'Night Lines',
      );
      final column = tester.getRect(find.byKey(const Key('album-art-column')));
      final row = tester.getRect(find.byType(TrackRow).first);
      expect(row.left, greaterThan(column.right));
      expect(row.top, lessThan(column.bottom));
      // Two discs, each with its heading, in order.
      expect(find.text('Disc 1'), findsOneWidget);
      expect(find.text('Disc 2'), findsOneWidget);
      expect(
        tester.getRect(find.text('Disc 2')).top,
        greaterThan(tester.getRect(find.text('Blue Hour')).top),
      );
      expect(find.byKey(const Key('album-format')), findsNothing);
      // The cover clears the toolbar, and no row repeats the album's
      // artist (UX-08).
      expect(column.top, LumeLayout.toolbarHeight + LumeDetail.headerTop);
      expect(
        find.descendant(
          of: find.byType(TrackRow),
          matching: find.text('Ada North'),
        ),
        findsNothing,
      );
      // The cover's colour bands the top of the page, full width (D-14).
      final band = tester.getRect(find.byKey(const Key('art-band')));
      expect(band.height, LumeArtColour.bandHeight);
      expect(band.top, LumeLayout.toolbarHeight);
      expect(band.width, 1280 - LumeSidebar.width);
      // Search stays at the right edge when the toolbar shows a trail.
      expect(
        tester.getRect(find.byType(PaletteButton)).right,
        closeTo(1280 - LumeLayout.gutter, 1),
      );
      await close(tester);
    });

    testWidgets('the album menu queues the whole album', (tester) async {
      await open(
        tester,
        (id) => '/music/album/$id',
        sql: albumSql,
        name: 'Night Lines',
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AlbumPage)),
      );
      await tester.tap(find.byKey(const ValueKey('album-more')));
      await tester.pumpAndSettle();
      expect(find.text('Play next'), findsOneWidget);
      expect(find.text('Show in folder'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('album-add-to-queue')));
      await settle(tester);
      expect(
        [for (final t in container.read(musicPlaybackProvider).tracks) t.title],
        ['Blue Hour', 'Amber'],
      );
      await close(tester);
    });

    testWidgets('a narrow album page puts the art above the songs', (
      tester,
    ) async {
      await open(
        tester,
        (id) => '/music/album/$id',
        sql: albumSql,
        name: 'Night Lines',
        size: const Size(900, 700),
      );
      expect(find.byKey(const Key('album-art-column')), findsNothing);
      expect(find.byType(TrackRow), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      await close(tester);
    });

    testWidgets('a short window gives the artist a shorter hero', (
      tester,
    ) async {
      await open(
        tester,
        (id) => '/music/artist/$id',
        sql: artistSql,
        name: 'Ada North',
        size: const Size(1366, 768),
      );
      final art = find.byKey(const Key('detail-art'));
      expect(tester.getSize(art).height, LumeDetail.compactArt);
      await close(tester);
    });

    testWidgets('an artist page: shelf by year, most played, two columns', (
      tester,
    ) async {
      await open(
        tester,
        (id) => '/music/artist/$id',
        sql: artistSql,
        name: 'Ada North',
      );
      // Second Light has no year, so it shows its song count; Night
      // Lines shows 2021.
      expect(find.text('2021'), findsOneWidget);
      final mostPlayed = find.byKey(const Key('artist-most-played'));
      expect(
        find.descendant(of: mostPlayed, matching: find.text('Coastline')),
        findsOneWidget,
      );
      // Most played is one ranked column, with the album beside each
      // title and the artist left out (UX-08).
      final topRow = find.descendant(
        of: mostPlayed,
        matching: find.byType(TrackRow),
      );
      expect(
        tester.getSize(topRow.first).width,
        tester.getSize(mostPlayed).width,
      );
      expect(
        find.descendant(of: mostPlayed, matching: find.text('Ada North')),
        findsNothing,
      );
      expect(find.text('All songs'), findsOneWidget);
      final songs = find.descendant(
        of: find.byKey(const Key('artist-songs')),
        matching: find.byType(TrackRow),
      );
      expect(songs, findsNWidgets(3));
      // The album goes under each title; the artist would be the same.
      expect(
        find.descendant(
          of: find.byKey(const Key('artist-songs')),
          matching: find.text('Night Lines'),
        ),
        findsNWidgets(2),
      );
      // Three songs split two and one: the third sits in the right column.
      expect(
        tester.getRect(songs.at(2)).left,
        greaterThan(tester.getRect(songs.at(0)).right),
      );
      await close(tester);
    });
  });
}
