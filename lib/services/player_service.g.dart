// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// PlayerEngine provider — swap with FakeEngine in tests.

@ProviderFor(playerEngine)
final playerEngineProvider = PlayerEngineProvider._();

/// PlayerEngine provider — swap with FakeEngine in tests.

final class PlayerEngineProvider
    extends $FunctionalProvider<PlayerEngine, PlayerEngine, PlayerEngine>
    with $Provider<PlayerEngine> {
  /// PlayerEngine provider — swap with FakeEngine in tests.
  PlayerEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playerEngineHash();

  @$internal
  @override
  $ProviderElement<PlayerEngine> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlayerEngine create(Ref ref) {
    return playerEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerEngine value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerEngine>(value),
    );
  }
}

String _$playerEngineHash() => r'4ba5212b67d9d2df8939c32ef8655db397a5e1d6';

/// Provides a PlayerService over the active PlayerEngine.

@ProviderFor(playerService)
final playerServiceProvider = PlayerServiceProvider._();

/// Provides a PlayerService over the active PlayerEngine.

final class PlayerServiceProvider
    extends $FunctionalProvider<PlayerService, PlayerService, PlayerService>
    with $Provider<PlayerService> {
  /// Provides a PlayerService over the active PlayerEngine.
  PlayerServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playerServiceHash();

  @$internal
  @override
  $ProviderElement<PlayerService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlayerService create(Ref ref) {
    return playerService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerService>(value),
    );
  }
}

String _$playerServiceHash() => r'8c6e223e188df7d7cbcc5571b113cca04ec7751d';
