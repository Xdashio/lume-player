// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playlist_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The playlists service over the app database.

@ProviderFor(playlistService)
final playlistServiceProvider = PlaylistServiceProvider._();

/// The playlists service over the app database.

final class PlaylistServiceProvider
    extends
        $FunctionalProvider<PlaylistService, PlaylistService, PlaylistService>
    with $Provider<PlaylistService> {
  /// The playlists service over the app database.
  PlaylistServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playlistServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playlistServiceHash();

  @$internal
  @override
  $ProviderElement<PlaylistService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlaylistService create(Ref ref) {
    return playlistService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaylistService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaylistService>(value),
    );
  }
}

String _$playlistServiceHash() => r'b2ec16cf7cd8875d9f17bc89b1dc0de48a783613';
