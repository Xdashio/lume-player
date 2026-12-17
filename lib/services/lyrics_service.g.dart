// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyrics_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's lyrics lookup.

@ProviderFor(lyricsService)
final lyricsServiceProvider = LyricsServiceProvider._();

/// The app's lyrics lookup.

final class LyricsServiceProvider
    extends $FunctionalProvider<LyricsService, LyricsService, LyricsService>
    with $Provider<LyricsService> {
  /// The app's lyrics lookup.
  LyricsServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lyricsServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lyricsServiceHash();

  @$internal
  @override
  $ProviderElement<LyricsService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LyricsService create(Ref ref) {
    return lyricsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LyricsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LyricsService>(value),
    );
  }
}

String _$lyricsServiceHash() => r'5f30c61d3eaa13e7985ad37a00a98b3d20010b78';
