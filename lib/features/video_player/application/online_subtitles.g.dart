// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'online_subtitles.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Searches OpenSubtitles for the video playing and downloads a pick.
/// Results are kept until another video opens.

@ProviderFor(OnlineSubtitles)
final onlineSubtitlesProvider = OnlineSubtitlesProvider._();

/// Searches OpenSubtitles for the video playing and downloads a pick.
/// Results are kept until another video opens.
final class OnlineSubtitlesProvider
    extends $NotifierProvider<OnlineSubtitles, OnlineSubtitlesState> {
  /// Searches OpenSubtitles for the video playing and downloads a pick.
  /// Results are kept until another video opens.
  OnlineSubtitlesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onlineSubtitlesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onlineSubtitlesHash();

  @$internal
  @override
  OnlineSubtitles create() => OnlineSubtitles();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnlineSubtitlesState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnlineSubtitlesState>(value),
    );
  }
}

String _$onlineSubtitlesHash() => r'24b8efbac6b3b3f42bdc7e7bd80ab51c9a708045';

/// Searches OpenSubtitles for the video playing and downloads a pick.
/// Results are kept until another video opens.

abstract class _$OnlineSubtitles extends $Notifier<OnlineSubtitlesState> {
  OnlineSubtitlesState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OnlineSubtitlesState, OnlineSubtitlesState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OnlineSubtitlesState, OnlineSubtitlesState>,
              OnlineSubtitlesState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
