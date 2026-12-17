// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'watch_session.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Watches what plays and keeps its history (docs/04 — Resume logic).
///
/// For each opened video: registers it by media key, offers or applies the
/// saved position per `player.resume`, saves the position every 5s of
/// playback, on pause, on a new file and on close, and takes Home's
/// thumbnail past 10%, 3s after playback last jumped, retaking a dark or
/// flat frame (V-02). The state is the pending resume offer, if any.

@ProviderFor(WatchSession)
final watchSessionProvider = WatchSessionProvider._();

/// Watches what plays and keeps its history (docs/04 — Resume logic).
///
/// For each opened video: registers it by media key, offers or applies the
/// saved position per `player.resume`, saves the position every 5s of
/// playback, on pause, on a new file and on close, and takes Home's
/// thumbnail past 10%, 3s after playback last jumped, retaking a dark or
/// flat frame (V-02). The state is the pending resume offer, if any.
final class WatchSessionProvider
    extends $NotifierProvider<WatchSession, ResumeOffer?> {
  /// Watches what plays and keeps its history (docs/04 — Resume logic).
  ///
  /// For each opened video: registers it by media key, offers or applies the
  /// saved position per `player.resume`, saves the position every 5s of
  /// playback, on pause, on a new file and on close, and takes Home's
  /// thumbnail past 10%, 3s after playback last jumped, retaking a dark or
  /// flat frame (V-02). The state is the pending resume offer, if any.
  WatchSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'watchSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$watchSessionHash();

  @$internal
  @override
  WatchSession create() => WatchSession();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ResumeOffer? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ResumeOffer?>(value),
    );
  }
}

String _$watchSessionHash() => r'9cba4bd4f638d31ef05206ee43525388e470b160';

/// Watches what plays and keeps its history (docs/04 — Resume logic).
///
/// For each opened video: registers it by media key, offers or applies the
/// saved position per `player.resume`, saves the position every 5s of
/// playback, on pause, on a new file and on close, and takes Home's
/// thumbnail past 10%, 3s after playback last jumped, retaking a dark or
/// flat frame (V-02). The state is the pending resume offer, if any.

abstract class _$WatchSession extends $Notifier<ResumeOffer?> {
  ResumeOffer? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ResumeOffer?, ResumeOffer?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ResumeOffer?, ResumeOffer?>,
              ResumeOffer?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
