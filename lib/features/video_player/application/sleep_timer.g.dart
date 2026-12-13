// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sleep_timer.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// App-side sleep timer (docs/04): counts down while a file is open, fades
/// the sound over the last 10 s, pauses and puts the volume back. "End of
/// file" has mpv stop at the end of the current file. Opening nothing (back
/// to Home) turns it off.

@ProviderFor(SleepTimer)
final sleepTimerProvider = SleepTimerProvider._();

/// App-side sleep timer (docs/04): counts down while a file is open, fades
/// the sound over the last 10 s, pauses and puts the volume back. "End of
/// file" has mpv stop at the end of the current file. Opening nothing (back
/// to Home) turns it off.
final class SleepTimerProvider
    extends $NotifierProvider<SleepTimer, SleepTimerState> {
  /// App-side sleep timer (docs/04): counts down while a file is open, fades
  /// the sound over the last 10 s, pauses and puts the volume back. "End of
  /// file" has mpv stop at the end of the current file. Opening nothing (back
  /// to Home) turns it off.
  SleepTimerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepTimerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepTimerHash();

  @$internal
  @override
  SleepTimer create() => SleepTimer();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SleepTimerState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SleepTimerState>(value),
    );
  }
}

String _$sleepTimerHash() => r'206969d56d3a58ecafdb6119fd553c074d16f71b';

/// App-side sleep timer (docs/04): counts down while a file is open, fades
/// the sound over the last 10 s, pauses and puts the volume back. "End of
/// file" has mpv stop at the end of the current file. Opening nothing (back
/// to Home) turns it off.

abstract class _$SleepTimer extends $Notifier<SleepTimerState> {
  SleepTimerState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SleepTimerState, SleepTimerState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SleepTimerState, SleepTimerState>,
              SleepTimerState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
