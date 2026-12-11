// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the [PlayerController] for the active [PlayerEngine].

@ProviderFor(playerController)
final playerControllerProvider = PlayerControllerProvider._();

/// Provides the [PlayerController] for the active [PlayerEngine].

final class PlayerControllerProvider
    extends
        $FunctionalProvider<
          PlayerController,
          PlayerController,
          PlayerController
        >
    with $Provider<PlayerController> {
  /// Provides the [PlayerController] for the active [PlayerEngine].
  PlayerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playerControllerHash();

  @$internal
  @override
  $ProviderElement<PlayerController> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlayerController create(Ref ref) {
    return playerController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerController>(value),
    );
  }
}

String _$playerControllerHash() => r'95f191e05da583c897e088cb6ad35ed743625e50';
