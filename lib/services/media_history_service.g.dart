// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'media_history_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The media key hasher; tests override it with a cheap one.

@ProviderFor(mediaKeyHasher)
final mediaKeyHasherProvider = MediaKeyHasherProvider._();

/// The media key hasher; tests override it with a cheap one.

final class MediaKeyHasherProvider
    extends $FunctionalProvider<MediaKeyHasher, MediaKeyHasher, MediaKeyHasher>
    with $Provider<MediaKeyHasher> {
  /// The media key hasher; tests override it with a cheap one.
  MediaKeyHasherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mediaKeyHasherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mediaKeyHasherHash();

  @$internal
  @override
  $ProviderElement<MediaKeyHasher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MediaKeyHasher create(Ref ref) {
    return mediaKeyHasher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MediaKeyHasher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MediaKeyHasher>(value),
    );
  }
}

String _$mediaKeyHasherHash() => r'3351a9f9f6f15610fbe5afac87ef4fad36bce163';

/// Where video thumbnails are kept: `<appSupport>/thumbnails/`.

@ProviderFor(thumbnailsDir)
final thumbnailsDirProvider = ThumbnailsDirProvider._();

/// Where video thumbnails are kept: `<appSupport>/thumbnails/`.

final class ThumbnailsDirProvider
    extends
        $FunctionalProvider<
          AsyncValue<Directory>,
          Directory,
          FutureOr<Directory>
        >
    with $FutureModifier<Directory>, $FutureProvider<Directory> {
  /// Where video thumbnails are kept: `<appSupport>/thumbnails/`.
  ThumbnailsDirProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'thumbnailsDirProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$thumbnailsDirHash();

  @$internal
  @override
  $FutureProviderElement<Directory> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Directory> create(Ref ref) {
    return thumbnailsDir(ref);
  }
}

String _$thumbnailsDirHash() => r'cbccffd8dd0fee30ee2526d225fe4cf6dcee5e79';

/// The history service over the app database.

@ProviderFor(mediaHistoryService)
final mediaHistoryServiceProvider = MediaHistoryServiceProvider._();

/// The history service over the app database.

final class MediaHistoryServiceProvider
    extends
        $FunctionalProvider<
          MediaHistoryService,
          MediaHistoryService,
          MediaHistoryService
        >
    with $Provider<MediaHistoryService> {
  /// The history service over the app database.
  MediaHistoryServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mediaHistoryServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mediaHistoryServiceHash();

  @$internal
  @override
  $ProviderElement<MediaHistoryService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MediaHistoryService create(Ref ref) {
    return mediaHistoryService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MediaHistoryService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MediaHistoryService>(value),
    );
  }
}

String _$mediaHistoryServiceHash() =>
    r'6b3170f1ed987190bfdb544b801e1c23bb4f4cdd';
