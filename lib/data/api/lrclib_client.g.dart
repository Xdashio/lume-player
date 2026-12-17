// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lrclib_client.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's LRCLIB client.

@ProviderFor(lrclibClient)
final lrclibClientProvider = LrclibClientProvider._();

/// The app's LRCLIB client.

final class LrclibClientProvider
    extends $FunctionalProvider<LrclibClient, LrclibClient, LrclibClient>
    with $Provider<LrclibClient> {
  /// The app's LRCLIB client.
  LrclibClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lrclibClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lrclibClientHash();

  @$internal
  @override
  $ProviderElement<LrclibClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LrclibClient create(Ref ref) {
    return lrclibClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LrclibClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LrclibClient>(value),
    );
  }
}

String _$lrclibClientHash() => r'6c38fd60f32c60ac964b1abc9fa98c45a97659fd';
