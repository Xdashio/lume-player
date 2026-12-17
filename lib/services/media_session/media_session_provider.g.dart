// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'media_session_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The OS media session (docs/05, OS media controls). Tests swap in a fake.

@ProviderFor(mediaSessionService)
final mediaSessionServiceProvider = MediaSessionServiceProvider._();

/// The OS media session (docs/05, OS media controls). Tests swap in a fake.

final class MediaSessionServiceProvider
    extends
        $FunctionalProvider<
          MediaSessionService,
          MediaSessionService,
          MediaSessionService
        >
    with $Provider<MediaSessionService> {
  /// The OS media session (docs/05, OS media controls). Tests swap in a fake.
  MediaSessionServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mediaSessionServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mediaSessionServiceHash();

  @$internal
  @override
  $ProviderElement<MediaSessionService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MediaSessionService create(Ref ref) {
    return mediaSessionService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MediaSessionService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MediaSessionService>(value),
    );
  }
}

String _$mediaSessionServiceHash() =>
    r'e3e1c91da80d4667c282e2a096a33b5d48122b54';
