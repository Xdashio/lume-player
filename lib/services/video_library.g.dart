// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_library.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The video library service over the app database.

@ProviderFor(videoLibraryService)
final videoLibraryServiceProvider = VideoLibraryServiceProvider._();

/// The video library service over the app database.

final class VideoLibraryServiceProvider
    extends
        $FunctionalProvider<
          VideoLibraryService,
          VideoLibraryService,
          VideoLibraryService
        >
    with $Provider<VideoLibraryService> {
  /// The video library service over the app database.
  VideoLibraryServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoLibraryServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoLibraryServiceHash();

  @$internal
  @override
  $ProviderElement<VideoLibraryService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VideoLibraryService create(Ref ref) {
    return videoLibraryService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoLibraryService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoLibraryService>(value),
    );
  }
}

String _$videoLibraryServiceHash() =>
    r'773a57e85be7737e6d5fbf086eb23ae018c3fcd6';

/// Whether the video folders are being scanned.

@ProviderFor(videoScanning)
final videoScanningProvider = VideoScanningProvider._();

/// Whether the video folders are being scanned.

final class VideoScanningProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  /// Whether the video folders are being scanned.
  VideoScanningProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoScanningProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoScanningHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return videoScanning(ref);
  }
}

String _$videoScanningHash() => r'36b0b8acc41f589467b5c488aa9396a55b51535e';
