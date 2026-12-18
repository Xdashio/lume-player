import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/services/settings_service.dart';

/// How the Songs table is laid out (D-09): the Artist and Album column
/// widths and the row density. Title takes the rest.
typedef SongsTableLayout = ({double artist, double album, bool compact});

/// The layout before anything is saved.
const defaultSongsTableLayout = (
  artist: LumeSongsTable.artistWidth,
  album: LumeSongsTable.albumWidth,
  compact: false,
);

/// Keeps a width inside what the resize edge allows.
double clampColumn(double width) =>
    width.clamp(LumeSongsTable.minColumn, LumeSongsTable.maxColumn);

/// [layout] fitted into a table [width] wide: when Title would get less
/// than [LumeSongsTable.minTitle], Artist and Album give up room in step,
/// down to [LumeSongsTable.minFitted] each. When Title would get more than
/// [LumeSongsTable.titleComfort], Artist and Album each take
/// [LumeSongsTable.extraShare] of the rest (UX-06). Every other column is
/// fixed: row padding, number, three gaps, length and the menu button.
SongsTableLayout fitSongsTable(SongsTableLayout layout, double width) {
  const fixed =
      LumeSpacing.sm * 2 +
      LumeSizes.trackNumber +
      LumeSpacing.md * 3 +
      LumeSizes.trackDuration +
      LumeSizes.minHit;
  final room = width - fixed - LumeSongsTable.minTitle;
  final columns = layout.artist + layout.album;
  final extra = width - fixed - columns - LumeSongsTable.titleComfort;
  if (extra > 0) {
    return (
      artist: layout.artist + extra * LumeSongsTable.extraShare,
      album: layout.album + extra * LumeSongsTable.extraShare,
      compact: layout.compact,
    );
  }
  if (room >= columns) return layout;
  final scale = (room / columns).clamp(0.0, 1.0);
  return (
    artist: (layout.artist * scale).clamp(
      LumeSongsTable.minFitted,
      layout.artist,
    ),
    album: (layout.album * scale).clamp(LumeSongsTable.minFitted, layout.album),
    compact: layout.compact,
  );
}

/// The Songs table layout, kept in `ui.songsTable` as JSON.
class SongsTableController extends Notifier<SongsTableLayout> {
  @override
  SongsTableLayout build() {
    // Shows the default at once and moves to the saved one when read.
    Future.microtask(_load);
    return defaultSongsTableLayout;
  }

  Future<void> _load() async {
    final raw = await ref
        .read(appDatabaseProvider)
        .settingsDao
        .getRawValue(SettingKeys.uiSongsTable);
    if (raw == null || !ref.mounted) return;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return;
      double width(Object? v, double fallback) =>
          v is num ? clampColumn(v.toDouble()) : fallback;
      state = (
        artist: width(map['artist'], state.artist),
        album: width(map['album'], state.album),
        compact: map['compact'] == true,
      );
    } on FormatException {
      return;
    }
  }

  /// Sets the Artist and Album widths (while a column edge is dragged).
  void resize({double? artist, double? album}) => state = (
    artist: artist == null ? state.artist : clampColumn(artist),
    album: album == null ? state.album : clampColumn(album),
    compact: state.compact,
  );

  /// Shows rows comfortable or compact.
  void setCompact({required bool compact}) {
    state = (artist: state.artist, album: state.album, compact: compact);
    unawaited(save());
  }

  /// Writes the layout, after a drag ends or the density changes.
  Future<void> save() => ref
      .read(appDatabaseProvider)
      .settingsDao
      .upsertRaw(
        SettingKeys.uiSongsTable,
        jsonEncode({
          'artist': state.artist,
          'album': state.album,
          'compact': state.compact,
        }),
      );
}

final songsTableProvider =
    NotifierProvider<SongsTableController, SongsTableLayout>(
      SongsTableController.new,
    );
