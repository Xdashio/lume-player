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

String _$libraryServiceHash() => r'1eea7a0c1d3c9deac0181222ef51d94adfb26e8f';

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
