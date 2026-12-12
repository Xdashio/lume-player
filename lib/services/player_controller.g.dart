// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns [PlayerState] for the UI (docs/02 — State flow).
///
/// mpv events → PlayerService → this controller → widgets.
/// User actions → this controller → PlayerService → mpv.
/// The controller never talks to the engine directly.

@ProviderFor(PlayerController)
final playerControllerProvider = PlayerControllerProvider._();

/// Owns [PlayerState] for the UI (docs/02 — State flow).
///
/// mpv events → PlayerService → this controller → widgets.
/// User actions → this controller → PlayerService → mpv.
/// The controller never talks to the engine directly.
final class PlayerControllerProvider
    extends $NotifierProvider<PlayerController, PlayerState> {
  /// Owns [PlayerState] for the UI (docs/02 — State flow).
  ///
  /// mpv events → PlayerService → this controller → widgets.
  /// User actions → this controller → PlayerService → mpv.
  /// The controller never talks to the engine directly.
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
  PlayerController create() => PlayerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerState>(value),
    );
  }
}

String _$playerControllerHash() => r'4242ddeef63254b2039cd4884b038526e78edcb7';

/// Owns [PlayerState] for the UI (docs/02 — State flow).
///
/// mpv events → PlayerService → this controller → widgets.
/// User actions → this controller → PlayerService → mpv.
/// The controller never talks to the engine directly.

abstract class _$PlayerController extends $Notifier<PlayerState> {
  PlayerState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlayerState, PlayerState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlayerState, PlayerState>,
              PlayerState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
