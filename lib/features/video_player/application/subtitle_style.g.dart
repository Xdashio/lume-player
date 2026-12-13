// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subtitle_style.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The subtitle style in use: Lume's overlay draws with it, and the style
/// page changes it live. Each change is saved to `subs.style` as the
/// default for every video once the user stops for a moment.

@ProviderFor(SubtitleStyleController)
final subtitleStyleControllerProvider = SubtitleStyleControllerProvider._();

/// The subtitle style in use: Lume's overlay draws with it, and the style
/// page changes it live. Each change is saved to `subs.style` as the
/// default for every video once the user stops for a moment.
final class SubtitleStyleControllerProvider
    extends $NotifierProvider<SubtitleStyleController, SubtitleStyleSetting> {
  /// The subtitle style in use: Lume's overlay draws with it, and the style
  /// page changes it live. Each change is saved to `subs.style` as the
  /// default for every video once the user stops for a moment.
  SubtitleStyleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subtitleStyleControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subtitleStyleControllerHash();

  @$internal
  @override
  SubtitleStyleController create() => SubtitleStyleController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubtitleStyleSetting value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubtitleStyleSetting>(value),
    );
  }
}

String _$subtitleStyleControllerHash() =>
    r'18d4e4c5e4bd12f6b80828a5fb33608a5618ba9d';

/// The subtitle style in use: Lume's overlay draws with it, and the style
/// page changes it live. Each change is saved to `subs.style` as the
/// default for every video once the user stops for a moment.

abstract class _$SubtitleStyleController
    extends $Notifier<SubtitleStyleSetting> {
  SubtitleStyleSetting build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SubtitleStyleSetting, SubtitleStyleSetting>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SubtitleStyleSetting, SubtitleStyleSetting>,
              SubtitleStyleSetting,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// True while the style page is open: the overlay then shows a sample
/// line when no subtitle is on screen, so changes can be seen.

@ProviderFor(SubtitleStylePreview)
final subtitleStylePreviewProvider = SubtitleStylePreviewProvider._();

/// True while the style page is open: the overlay then shows a sample
/// line when no subtitle is on screen, so changes can be seen.
final class SubtitleStylePreviewProvider
    extends $NotifierProvider<SubtitleStylePreview, bool> {
  /// True while the style page is open: the overlay then shows a sample
  /// line when no subtitle is on screen, so changes can be seen.
  SubtitleStylePreviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subtitleStylePreviewProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subtitleStylePreviewHash();

  @$internal
  @override
  SubtitleStylePreview create() => SubtitleStylePreview();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$subtitleStylePreviewHash() =>
    r'e9efe02ad2b3032283ef4b583e2d89de22bc460e';

/// True while the style page is open: the overlay then shows a sample
/// line when no subtitle is on screen, so changes can be seen.

abstract class _$SubtitleStylePreview extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Who draws the subtitles now: true for mpv (inside the picture), false
/// for Lume's overlay.

@ProviderFor(subtitlesDrawnByMpv)
final subtitlesDrawnByMpvProvider = SubtitlesDrawnByMpvProvider._();

/// Who draws the subtitles now: true for mpv (inside the picture), false
/// for Lume's overlay.

final class SubtitlesDrawnByMpvProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Who draws the subtitles now: true for mpv (inside the picture), false
  /// for Lume's overlay.
  SubtitlesDrawnByMpvProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subtitlesDrawnByMpvProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subtitlesDrawnByMpvHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return subtitlesDrawnByMpv(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$subtitlesDrawnByMpvHash() =>
    r'bee009ae8fc1845902f439890ad7284d1f81cb04';

/// Keeps mpv's own subtitle drawing in step with [subtitlesDrawnByMpv] and
/// the C key: mpv shows subtitles only when it is the one drawing them and
/// they are switched on.

@ProviderFor(SubtitleRenderer)
final subtitleRendererProvider = SubtitleRendererProvider._();

/// Keeps mpv's own subtitle drawing in step with [subtitlesDrawnByMpv] and
/// the C key: mpv shows subtitles only when it is the one drawing them and
/// they are switched on.
final class SubtitleRendererProvider
    extends $NotifierProvider<SubtitleRenderer, void> {
  /// Keeps mpv's own subtitle drawing in step with [subtitlesDrawnByMpv] and
  /// the C key: mpv shows subtitles only when it is the one drawing them and
  /// they are switched on.
  SubtitleRendererProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subtitleRendererProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subtitleRendererHash();

  @$internal
  @override
  SubtitleRenderer create() => SubtitleRenderer();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$subtitleRendererHash() => r'800d1968340b4b939130ce0a9ae46b81d5cbfc98';

/// Keeps mpv's own subtitle drawing in step with [subtitlesDrawnByMpv] and
/// the C key: mpv shows subtitles only when it is the one drawing them and
/// they are switched on.

abstract class _$SubtitleRenderer extends $Notifier<void> {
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
