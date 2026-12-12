// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subtitle_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's online subtitle service.

@ProviderFor(subtitleService)
final subtitleServiceProvider = SubtitleServiceProvider._();

/// The app's online subtitle service.

final class SubtitleServiceProvider
    extends
        $FunctionalProvider<SubtitleService, SubtitleService, SubtitleService>
    with $Provider<SubtitleService> {
  /// The app's online subtitle service.
  SubtitleServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subtitleServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subtitleServiceHash();

  @$internal
  @override
  $ProviderElement<SubtitleService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SubtitleService create(Ref ref) {
    return subtitleService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubtitleService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubtitleService>(value),
    );
  }
}

String _$subtitleServiceHash() => r'8158f2da791bb522d391e9b0523e57bbcbb717c3';
