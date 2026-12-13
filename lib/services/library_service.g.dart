// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(libraryService)
final libraryServiceProvider = LibraryServiceProvider._();

final class LibraryServiceProvider
    extends $FunctionalProvider<LibraryService, LibraryService, LibraryService>
    with $Provider<LibraryService> {
  LibraryServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryServiceHash();

  @$internal
  @override
  $ProviderElement<LibraryService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LibraryService create(Ref ref) {
    return libraryService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibraryService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibraryService>(value),
    );
  }
}

String _$libraryServiceHash() => r'ae17a9647831b0d9cbe05bf7f4998deddf2b92ac';

/// `<appCache>/art`, where album covers are cached (P5-02).

@ProviderFor(coverArtDir)
final coverArtDirProvider = CoverArtDirProvider._();

/// `<appCache>/art`, where album covers are cached (P5-02).

final class CoverArtDirProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// `<appCache>/art`, where album covers are cached (P5-02).
  CoverArtDirProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'coverArtDirProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$coverArtDirHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return coverArtDir(ref);
  }
}

String _$coverArtDirHash() => r'8ac442779dd875bbf87e49d53f20c89c22a12e4c';

/// Scan progress for the UI.

@ProviderFor(libraryScanProgress)
final libraryScanProgressProvider = LibraryScanProgressProvider._();

/// Scan progress for the UI.

final class LibraryScanProgressProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScanProgress>,
          ScanProgress,
          Stream<ScanProgress>
        >
    with $FutureModifier<ScanProgress>, $StreamProvider<ScanProgress> {
  /// Scan progress for the UI.
  LibraryScanProgressProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryScanProgressProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryScanProgressHash();

  @$internal
  @override
  $StreamProviderElement<ScanProgress> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<ScanProgress> create(Ref ref) {
    return libraryScanProgress(ref);
  }
}

String _$libraryScanProgressHash() =>
    r'0bc636fa2b88fe5c9cf5f5f6df24578e43bc3621';
