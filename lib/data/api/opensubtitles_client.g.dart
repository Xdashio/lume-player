// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'opensubtitles_client.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's OpenSubtitles client.

@ProviderFor(openSubtitlesClient)
final openSubtitlesClientProvider = OpenSubtitlesClientProvider._();

/// The app's OpenSubtitles client.

final class OpenSubtitlesClientProvider
    extends
        $FunctionalProvider<
          OpenSubtitlesClient,
          OpenSubtitlesClient,
          OpenSubtitlesClient
        >
    with $Provider<OpenSubtitlesClient> {
  /// The app's OpenSubtitles client.
  OpenSubtitlesClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openSubtitlesClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openSubtitlesClientHash();

  @$internal
  @override
  $ProviderElement<OpenSubtitlesClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OpenSubtitlesClient create(Ref ref) {
    return openSubtitlesClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OpenSubtitlesClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OpenSubtitlesClient>(value),
    );
  }
}

String _$openSubtitlesClientHash() =>
    r'ef9828b9bc2abc7dd587a6a8fe17af242e9ba090';
