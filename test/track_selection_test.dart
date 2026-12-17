import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/track_selection.dart';

Track _track(int id) => Track(
  id: id,
  path: '/m/$id.flac',
  folderId: 1,
  mtime: 0,
  title: 'Song $id',
  artist: 'A',
  albumArtist: 'A',
  album: 'B',
  albumId: 1,
  artistId: 1,
  durationMs: 1000,
  hasEmbeddedLyrics: false,
  playCount: 0,
);

void main() {
  final tracks = [for (var i = 1; i <= 6; i++) _track(i)];
  late ProviderContainer container;
  late TrackSelection selection;
  Set<int> ids() => container.read(trackSelectionProvider('songs')).ids;

  setUp(() {
    container = ProviderContainer();
    container.listen(trackSelectionProvider('songs'), (_, _) {});
    selection = container.read(trackSelectionProvider('songs').notifier);
  });
  tearDown(() => container.dispose());

  test('a click picks one song and a second click another', () {
    selection.click(tracks, 1);
    expect(ids(), {2});
    selection.click(tracks, 3);
    expect(ids(), {4});
  });

  test('Ctrl adds and removes, Shift picks a run either way', () {
    selection.click(tracks, 1);
    selection.click(tracks, 4, toggle: true);
    expect(ids(), {2, 5});
    selection.click(tracks, 1, toggle: true);
    expect(ids(), {5});
    // The run starts at the last clicked row (song 2) either way.
    selection.click(tracks, 3, range: true);
    expect(ids(), {2, 3, 4});
    selection.click(tracks, 0, range: true);
    expect(ids(), {1, 2});
  });

  test('a right-click keeps the picks it lands on, else picks only its '
      'row', () {
    selection.click(tracks, 0);
    selection.click(tracks, 2, range: true);
    selection.pickForMenu(tracks, 1);
    expect(ids(), {1, 2, 3});
    selection.pickForMenu(tracks, 5);
    expect(ids(), {6});
  });

  test('picks come back in list order and Ctrl+A, Esc work', () {
    selection.click(tracks, 4);
    selection.click(tracks, 0, toggle: true);
    expect(selection.picked(tracks).map((t) => t.id), [1, 5]);
    selection.selectAll(tracks);
    expect(ids().length, 6);
    selection.clear();
    expect(ids(), isEmpty);
  });

  test('each list keeps its own picks', () {
    selection.click(tracks, 0);
    container.listen(trackSelectionProvider('album-1'), (_, _) {});
    expect(container.read(trackSelectionProvider('album-1')).ids, isEmpty);
  });
}
