// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subtitle_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where synced subtitles are written (tests point it elsewhere).

@ProviderFor(syncedDir)
final syncedDirProvider = SyncedDirProvider._();

/// Where synced subtitles are written (tests point it elsewhere).

final class SyncedDirProvider
    extends $FunctionalProvider<SyncedDir, SyncedDir, SyncedDir>
    with $Provider<SyncedDir> {
  /// Where synced subtitles are written (tests point it elsewhere).
  SyncedDirProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncedDirProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncedDirHash();

  @$internal
  @override
  $ProviderElement<SyncedDir> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncedDir create(Ref ref) {
    return syncedDir(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncedDir value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncedDir>(value),
    );
  }
}

String _$syncedDirHash() => r'635c5bc577bab1a594e4d871cf62dbf189d13c38';

/// Automatic subtitle sync for the video playing now (P4-06, docs/05 —
/// SyncService flow): Start sync (quick) and Deep sync on the Sync page.
///
/// On success the synced file is loaded and shown, listed in
/// `external_subtitles` (source `synced`), the offset goes back to 0 and
/// the report carries the shift for the toast.

@ProviderFor(SubtitleSync)
final subtitleSyncProvider = SubtitleSyncProvider._();

/// Automatic subtitle sync for the video playing now (P4-06, docs/05 —
/// SyncService flow): Start sync (quick) and Deep sync on the Sync page.
///
/// On success the synced file is loaded and shown, listed in
/// `external_subtitles` (source `synced`), the offset goes back to 0 and
/// the report carries the shift for the toast.
final class SubtitleSyncProvider
    extends $NotifierProvider<SubtitleSync, SubtitleSyncState> {
  /// Automatic subtitle sync for the video playing now (P4-06, docs/05 —
  /// SyncService flow): Start sync (quick) and Deep sync on the Sync page.
  ///
  /// On success the synced file is loaded and shown, listed in
  /// `external_subtitles` (source `synced`), the offset goes back to 0 and
  /// the report carries the shift for the toast.
  SubtitleSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subtitleSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subtitleSyncHash();

  @$internal
  @override
  SubtitleSync create() => SubtitleSync();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubtitleSyncState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubtitleSyncState>(value),
    );
  }
}

String _$subtitleSyncHash() => r'e0f61bf0c308fdf168d056a51da91dd07e5297a6';

/// Automatic subtitle sync for the video playing now (P4-06, docs/05 —
/// SyncService flow): Start sync (quick) and Deep sync on the Sync page.
///
/// On success the synced file is loaded and shown, listed in
/// `external_subtitles` (source `synced`), the offset goes back to 0 and
/// the report carries the shift for the toast.

abstract class _$SubtitleSync extends $Notifier<SubtitleSyncState> {
  SubtitleSyncState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SubtitleSyncState, SubtitleSyncState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SubtitleSyncState, SubtitleSyncState>,
              SubtitleSyncState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
