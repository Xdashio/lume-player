// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audio_output_watcher.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(audioOutputProbe)
final audioOutputProbeProvider = AudioOutputProbeProvider._();

final class AudioOutputProbeProvider
    extends
        $FunctionalProvider<
          AudioOutputProbe,
          AudioOutputProbe,
          AudioOutputProbe
        >
    with $Provider<AudioOutputProbe> {
  AudioOutputProbeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'audioOutputProbeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$audioOutputProbeHash();

  @$internal
  @override
  $ProviderElement<AudioOutputProbe> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AudioOutputProbe create(Ref ref) {
    return audioOutputProbe(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AudioOutputProbe value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AudioOutputProbe>(value),
    );
  }
}

String _$audioOutputProbeHash() => r'3c5e40d87a90f063d3e48c6d79dbae02bf9a4ca6';

/// Keeps the player's audio output current while a file is open, and
/// applies the delay saved for it (P2-05b): plug in Bluetooth headphones
/// and their delay is back within a few seconds.

@ProviderFor(AudioOutputWatcher)
final audioOutputWatcherProvider = AudioOutputWatcherProvider._();

/// Keeps the player's audio output current while a file is open, and
/// applies the delay saved for it (P2-05b): plug in Bluetooth headphones
/// and their delay is back within a few seconds.
final class AudioOutputWatcherProvider
    extends $NotifierProvider<AudioOutputWatcher, void> {
  /// Keeps the player's audio output current while a file is open, and
  /// applies the delay saved for it (P2-05b): plug in Bluetooth headphones
  /// and their delay is back within a few seconds.
  AudioOutputWatcherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'audioOutputWatcherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$audioOutputWatcherHash();

  @$internal
  @override
  AudioOutputWatcher create() => AudioOutputWatcher();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$audioOutputWatcherHash() =>
    r'ceb004125e3c7b98abc8a569de735921bd9a6c15';

/// Keeps the player's audio output current while a file is open, and
/// applies the delay saved for it (P2-05b): plug in Bluetooth headphones
/// and their delay is back within a few seconds.

abstract class _$AudioOutputWatcher extends $Notifier<void> {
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
