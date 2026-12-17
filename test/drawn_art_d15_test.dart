import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/playlists/presentation/playlist_page.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';

Track _track(int id, String? artHash) => Track(
  id: id,
  path: '/m/$id.mp3',
  folderId: 1,
  mtime: 1,
  title: 'T$id',
  artist: 'A',
  albumArtist: 'A',
  album: 'B',
  albumId: id,
  artistId: 1,
  durationMs: 1000,
  hasEmbeddedLyrics: false,
  playCount: 0,
  artHash: artHash,
);

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('lume_mosaic_'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> show(WidgetTester tester, List<String> hashes) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [coverArtDirProvider.overrideWith((ref) async => dir.path)],
        child: MaterialApp(
          home: Center(
            child: CoverMosaic(
              artHashes: hashes,
              size: 200,
              fallback: const PlaceholderArt(key: Key('fallback'), size: 200),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  List<Rect> tiles(WidgetTester tester) => [
    for (final element in find.byType(Image).evaluate())
      tester.getRect(find.byWidget(element.widget)),
  ];

  testWidgets('one cover fills the square', (tester) async {
    await show(tester, ['a']);
    expect(tiles(tester).single.size, const Size.square(200));
  });

  testWidgets('two covers sit side by side', (tester) async {
    await show(tester, ['a', 'b']);
    expect(tiles(tester).map((r) => r.size), [
      const Size(100, 200),
      const Size(100, 200),
    ]);
  });

  testWidgets('three: one on the left, two stacked on the right', (
    tester,
  ) async {
    await show(tester, ['a', 'b', 'c']);
    expect(tiles(tester).map((r) => r.size), [
      const Size(100, 200),
      const Size(100, 100),
      const Size(100, 100),
    ]);
  });

  testWidgets('four or more make a 2x2 grid of the first four', (tester) async {
    await show(tester, ['a', 'b', 'c', 'd', 'e']);
    expect(tiles(tester), hasLength(4));
    expect(
      tiles(tester).every((r) => r.size == const Size.square(100)),
      isTrue,
    );
  });

  testWidgets('no covers shows the drawn cover', (tester) async {
    await show(tester, []);
    expect(find.byKey(const Key('fallback')), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  test('a playlist takes its first four different album covers', () {
    final tracks = [
      _track(1, 'a'),
      _track(2, null),
      _track(3, 'a'),
      _track(4, 'b'),
      _track(5, 'c'),
      _track(6, 'd'),
      _track(7, 'e'),
    ];
    expect(playlistCovers(tracks), ['a', 'b', 'c', 'd']);
    expect(playlistCovers([_track(1, null)]), isEmpty);
  });
}
