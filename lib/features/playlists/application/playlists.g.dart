// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playlists.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What the playlist screens ask for: making, changing and deleting
/// playlists and carrying them in and out as .m3u files. Widgets read
/// this and show a failure as a toast (docs/02 · Errors). Kept alive:
/// its calls span file dialogs, and nothing watches it in between.

@ProviderFor(PlaylistActions)
final playlistActionsProvider = PlaylistActionsProvider._();

/// What the playlist screens ask for: making, changing and deleting
/// playlists and carrying them in and out as .m3u files. Widgets read
/// this and show a failure as a toast (docs/02 · Errors). Kept alive:
/// its calls span file dialogs, and nothing watches it in between.
final class PlaylistActionsProvider
    extends $NotifierProvider<PlaylistActions, void> {
  /// What the playlist screens ask for: making, changing and deleting
  /// playlists and carrying them in and out as .m3u files. Widgets read
  /// this and show a failure as a toast (docs/02 · Errors). Kept alive:
  /// its calls span file dialogs, and nothing watches it in between.
  PlaylistActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playlistActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playlistActionsHash();

  @$internal
  @override
  PlaylistActions create() => PlaylistActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$playlistActionsHash() => r'a0c5b8f66f33ddc6aa09acdef55714320c41690b';

/// What the playlist screens ask for: making, changing and deleting
/// playlists and carrying them in and out as .m3u files. Widgets read
/// this and show a failure as a toast (docs/02 · Errors). Kept alive:
/// its calls span file dialogs, and nothing watches it in between.

abstract class _$PlaylistActions extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
