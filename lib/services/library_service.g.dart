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

/// The colours of cover [hash] (D-14), or null when it has none.

@ProviderFor(artPalette)
final artPaletteProvider = ArtPaletteFamily._();

/// The colours of cover [hash] (D-14), or null when it has none.

final class ArtPaletteProvider
    extends
        $FunctionalProvider<
          AsyncValue<ArtPalette?>,
          ArtPalette?,
          FutureOr<ArtPalette?>
        >
    with $FutureModifier<ArtPalette?>, $FutureProvider<ArtPalette?> {
  /// The colours of cover [hash] (D-14), or null when it has none.
  ArtPaletteProvider._({
    required ArtPaletteFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'artPaletteProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$artPaletteHash();

  @override
  String toString() {
    return r'artPaletteProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ArtPalette?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ArtPalette?> create(Ref ref) {
    final argument = this.argument as String;
    return artPalette(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ArtPaletteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$artPaletteHash() => r'57aeb21d004e1e4f503720a35a236ed1d4f211ce';

/// The colours of cover [hash] (D-14), or null when it has none.

final class ArtPaletteFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ArtPalette?>, String> {
  ArtPaletteFamily._()
    : super(
        retry: null,
        name: r'artPaletteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The colours of cover [hash] (D-14), or null when it has none.

  ArtPaletteProvider call(String hash) =>
      ArtPaletteProvider._(argument: hash, from: this);

  @override
  String toString() => r'artPaletteProvider';
}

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
