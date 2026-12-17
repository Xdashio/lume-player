// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_thumbnails.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The frame judge; tests override it.

@ProviderFor(frameJudge)
final frameJudgeProvider = FrameJudgeProvider._();

/// The frame judge; tests override it.

final class FrameJudgeProvider
    extends $FunctionalProvider<FrameJudge, FrameJudge, FrameJudge>
    with $Provider<FrameJudge> {
  /// The frame judge; tests override it.
  FrameJudgeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'frameJudgeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$frameJudgeHash();

  @$internal
  @override
  $ProviderElement<FrameJudge> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FrameJudge create(Ref ref) {
    return frameJudge(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FrameJudge value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FrameJudge>(value),
    );
  }
}

String _$frameJudgeHash() => r'dd8198a4e7400420a6950f4904056bfd4e97b78d';
