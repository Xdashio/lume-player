import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/data/db/database.dart';

/// The songs picked in one list: their ids, and the row a Shift-click
/// range starts from.
typedef TrackSelectionState = ({Set<int> ids, int? anchor});

const _none = (ids: <int>{}, anchor: null);

/// Which songs are selected in one song list (docs/07 — Selecting songs).
/// A click picks one row, Ctrl or Cmd adds or removes a row, Shift picks
/// the rows from the last clicked one. Keyed by the list, so the Songs
/// table and an album page keep their own picks. Rows are kept by song
/// id, so a picked song stays picked when the list is sorted again.
class TrackSelection extends Notifier<TrackSelectionState> {
  TrackSelection(this.list);

  /// Which list: like "songs", "album-12" or "playlist-3".
  final String list;

  @override
  TrackSelectionState build() => _none;

  /// A click on the row at [index] of [tracks].
  void click(
    List<Track> tracks,
    int index, {
    bool range = false,
    bool toggle = false,
  }) {
    final id = tracks[index].id;
    final anchor = state.anchor;
    if (range && anchor != null && anchor < tracks.length) {
      final (from, to) = anchor <= index ? (anchor, index) : (index, anchor);
      state = (
        ids: {
          if (toggle) ...state.ids,
          for (var i = from; i <= to; i++) tracks[i].id,
        },
        anchor: anchor,
      );
    } else if (toggle) {
      final ids = {...state.ids};
      if (!ids.remove(id)) ids.add(id);
      state = (ids: ids, anchor: index);
    } else {
      state = (ids: {id}, anchor: index);
    }
  }

  /// A right-click on a row: keeps the picks when the row is one of
  /// them, so the menu acts on all of them; otherwise picks only it.
  void pickForMenu(List<Track> tracks, int index) {
    if (state.ids.contains(tracks[index].id)) return;
    state = (ids: {tracks[index].id}, anchor: index);
  }

  /// Ctrl+A.
  void selectAll(List<Track> tracks) =>
      state = (ids: {for (final t in tracks) t.id}, anchor: state.anchor);

  /// Esc, or after the picks were acted on.
  void clear() {
    if (state.ids.isNotEmpty) state = _none;
  }

  /// The picked songs of [tracks], in list order.
  List<Track> picked(List<Track> tracks) => [
    for (final t in tracks)
      if (state.ids.contains(t.id)) t,
  ];
}

/// One [TrackSelection] per list, gone when no row shows it.
final trackSelectionProvider = NotifierProvider.autoDispose
    .family<TrackSelection, TrackSelectionState, String>(TrackSelection.new);
