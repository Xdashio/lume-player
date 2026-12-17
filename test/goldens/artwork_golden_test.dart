@Tags(['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/data/db/database.dart' hide Playlist;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/library_cards.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:material_ui/material_ui.dart';

/// Loads Plus Jakarta Sans and Lucide so the goldens show real text and icons.
Future<void> _loadFonts() async {
  final font = FontLoader(LumeType.fontFamily);
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    font.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
  }
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
    );
  await Future.wait([font.load(), lucide.load()]);
}

class _Idle extends MusicPlaybackController {
  @override
  MusicPlayback build() => const MusicPlayback();
}

Track _track(int id, String title, String artist, String album) => Track(
  id: id,
  path: '/music/$id.mp3',
  folderId: 1,
  mtime: 1,
  title: title,
  artist: artist,
  albumArtist: artist,
  album: album,
  albumId: id,
  artistId: id,
  durationMs: 200000,
  hasEmbeddedLyrics: false,
  playCount: 0,
);

AlbumSummary _album(int id, String title, String artist) => AlbumSummary(
  id: id,
  title: title,
  albumArtist: artist,
  year: null,
  artHash: null,
  trackCount: 3,
  durationMs: 600000,
);

Future<void> _shot(
  WidgetTester tester,
  Size size,
  Widget child,
  String name,
) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [musicPlaybackProvider.overrideWith(_Idle.new)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: lumeTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(LumeSpacing.lg),
            child: child,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await expectLater(
    find.byType(Scaffold),
    matchesGoldenFile('artwork/$name.png'),
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('placeholder art for albums, artists and the mini bar', (
    tester,
  ) async {
    const albums = [
      ('Harmattan', 'Ama Owusu'),
      ('Night Drive', 'Various'),
      ('Paper Boats', 'Esi Darko'),
      ('River Songs', 'Ama Owusu'),
      ('Small Hours', 'Esi Darko'),
      (unknownAlbum, unknownArtist),
    ];
    const artists = ['Ama Owusu', 'Kofi Mensah', 'Akos', unknownArtist];
    await _shot(
      tester,
      const Size(700, 380),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: LumeSpacing.lg,
        children: [
          Row(
            spacing: LumeSpacing.md,
            children: [
              for (final (album, artist) in albums)
                AlbumArt(
                  artHash: null,
                  seed: albumArtSeed(album, artist),
                  size: 96,
                  radius: LumeRadius.md,
                ),
            ],
          ),
          Row(
            spacing: LumeSpacing.md,
            children: [
              for (final artist in artists)
                AlbumArt(
                  artHash: null,
                  seed: artist,
                  kind: ArtKind.artist,
                  size: 96,
                  radius: 48,
                ),
            ],
          ),
          Row(
            spacing: LumeSpacing.md,
            children: [
              for (final (album, artist) in albums)
                AlbumArt(artHash: null, seed: albumArtSeed(album, artist)),
            ],
          ),
        ],
      ),
      'placeholders',
    );
  });

  testWidgets('unknown tags are quieter and long titles stay on one line', (
    tester,
  ) async {
    await _shot(
      tester,
      const Size(760, 520),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 230,
            child: Row(
              spacing: LumeSpacing.lg,
              children: [
                SizedBox(
                  width: 170,
                  child: AlbumCard(album: _album(1, 'Harmattan', 'Ama Owusu')),
                ),
                SizedBox(
                  width: 170,
                  child: AlbumCard(
                    album: _album(2, unknownAlbum, unknownArtist),
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: AlbumCard(
                    album: _album(
                      3,
                      'A Very Long Album Title That Will Not Fit On A Card',
                      'Somebody With A Remarkably Long Name',
                    ),
                  ),
                ),
              ],
            ),
          ),
          TrackRow(
            track: _track(1, 'Dry Season', 'Ama Owusu', 'Harmattan'),
            number: 1,
          ),
          TrackRow(
            track: _track(2, 'Track 02', unknownArtist, unknownAlbum),
            number: 2,
          ),
          TrackRow(
            track: _track(
              3,
              'An Extraordinarily Long Song Title That Keeps Going Well Past '
                  'The Column',
              'Somebody With A Remarkably Long Name And Friends',
              'A Very Long Album Title That Will Not Fit',
            ),
            number: 3,
          ),
        ],
      ),
      'unknown_and_long',
    );
  });
}
