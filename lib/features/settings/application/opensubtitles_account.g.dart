// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'opensubtitles_account.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The OpenSubtitles account and API key, read from the client and its
/// secure store each time Settings opens.

@ProviderFor(OsAccountController)
final osAccountControllerProvider = OsAccountControllerProvider._();

/// The OpenSubtitles account and API key, read from the client and its
/// secure store each time Settings opens.
final class OsAccountControllerProvider
    extends $AsyncNotifierProvider<OsAccountController, OsAccountState> {
  /// The OpenSubtitles account and API key, read from the client and its
  /// secure store each time Settings opens.
  OsAccountControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'osAccountControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$osAccountControllerHash();

  @$internal
  @override
  OsAccountController create() => OsAccountController();
}

String _$osAccountControllerHash() =>
    r'd9ebdd4ae316016db7084fa4a1121e1d3bd5f4b3';

/// The OpenSubtitles account and API key, read from the client and its
/// secure store each time Settings opens.

abstract class _$OsAccountController extends $AsyncNotifier<OsAccountState> {
  FutureOr<OsAccountState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<OsAccountState>, OsAccountState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<OsAccountState>, OsAccountState>,
              AsyncValue<OsAccountState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
