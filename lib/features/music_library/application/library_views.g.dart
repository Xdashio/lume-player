// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_views.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Songs list order. Picking the field already used flips the
/// direction; a new field starts A to Z, short to long, or newest first.
/// Kept while the app runs, like the open tab.

@ProviderFor(SongOrderController)
final songOrderControllerProvider = SongOrderControllerProvider._();

/// The Songs list order. Picking the field already used flips the
/// direction; a new field starts A to Z, short to long, or newest first.
/// Kept while the app runs, like the open tab.
final class SongOrderControllerProvider
    extends $NotifierProvider<SongOrderController, SongOrder> {
  /// The Songs list order. Picking the field already used flips the
  /// direction; a new field starts A to Z, short to long, or newest first.
  /// Kept while the app runs, like the open tab.
  SongOrderControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'songOrderControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$songOrderControllerHash();

  @$internal
  @override
  SongOrderController create() => SongOrderController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SongOrder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SongOrder>(value),
    );
  }
}

String _$songOrderControllerHash() =>
    r'd1d3c0417c88eda6037efc4e86f6910db34475c6';

/// The Songs list order. Picking the field already used flips the
/// direction; a new field starts A to Z, short to long, or newest first.
/// Kept while the app runs, like the open tab.

abstract class _$SongOrderController extends $Notifier<SongOrder> {
  SongOrder build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SongOrder, SongOrder>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SongOrder, SongOrder>,
              SongOrder,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The open Music tab: 0 Songs, 1 Albums, 2 Artists, 3 Playlists. Kept
/// so coming back from an album page shows the same tab.

@ProviderFor(MusicTab)
final musicTabProvider = MusicTabProvider._();

/// The open Music tab: 0 Songs, 1 Albums, 2 Artists, 3 Playlists. Kept
/// so coming back from an album page shows the same tab.
final class MusicTabProvider extends $NotifierProvider<MusicTab, int> {
  /// The open Music tab: 0 Songs, 1 Albums, 2 Artists, 3 Playlists. Kept
  /// so coming back from an album page shows the same tab.
  MusicTabProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicTabProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicTabHash();

  @$internal
  @override
  MusicTab create() => MusicTab();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$musicTabHash() => r'e67e12bb02a63573f8eface4453fcc36a5833897';

/// The open Music tab: 0 Songs, 1 Albums, 2 Artists, 3 Playlists. Kept
/// so coming back from an album page shows the same tab.

abstract class _$MusicTab extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Every album with its song count and length.

@ProviderFor(libraryAlbums)
final libraryAlbumsProvider = LibraryAlbumsProvider._();

/// Every album with its song count and length.

final class LibraryAlbumsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AlbumSummary>>,
          List<AlbumSummary>,
          Stream<List<AlbumSummary>>
        >
    with
        $FutureModifier<List<AlbumSummary>>,
        $StreamProvider<List<AlbumSummary>> {
  /// Every album with its song count and length.
  LibraryAlbumsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryAlbumsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryAlbumsHash();

  @$internal
  @override
  $StreamProviderElement<List<AlbumSummary>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<AlbumSummary>> create(Ref ref) {
    return libraryAlbums(ref);
  }
}

String _$libraryAlbumsHash() => r'aa9353624896f5f83e048b9a1efe277cddce7ba2';

/// Every artist with song and album counts.

@ProviderFor(libraryArtists)
final libraryArtistsProvider = LibraryArtistsProvider._();

/// Every artist with song and album counts.

final class LibraryArtistsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ArtistSummary>>,
          List<ArtistSummary>,
          Stream<List<ArtistSummary>>
        >
    with
        $FutureModifier<List<ArtistSummary>>,
        $StreamProvider<List<ArtistSummary>> {
  /// Every artist with song and album counts.
  LibraryArtistsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryArtistsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryArtistsHash();

  @$internal
  @override
  $StreamProviderElement<List<ArtistSummary>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<ArtistSummary>> create(Ref ref) {
    return libraryArtists(ref);
  }
}

String _$libraryArtistsHash() => r'3241f4bf0f33d0f015ff82b5ebd98aa8a2e798da';

/// One album, or null once it has left the library.

@ProviderFor(albumSummary)
final albumSummaryProvider = AlbumSummaryFamily._();

/// One album, or null once it has left the library.

final class AlbumSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<AlbumSummary?>,
          AlbumSummary?,
          Stream<AlbumSummary?>
        >
    with $FutureModifier<AlbumSummary?>, $StreamProvider<AlbumSummary?> {
  /// One album, or null once it has left the library.
  AlbumSummaryProvider._({
    required AlbumSummaryFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'albumSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$albumSummaryHash();

  @override
  String toString() {
    return r'albumSummaryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<AlbumSummary?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<AlbumSummary?> create(Ref ref) {
    final argument = this.argument as int;
    return albumSummary(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AlbumSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$albumSummaryHash() => r'042cce7bf35425456ec53da2339dfea0f5d33eae';

/// One album, or null once it has left the library.

final class AlbumSummaryFamily extends $Family
    with $FunctionalFamilyOverride<Stream<AlbumSummary?>, int> {
  AlbumSummaryFamily._()
    : super(
        retry: null,
        name: r'albumSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One album, or null once it has left the library.

  AlbumSummaryProvider call(int id) =>
      AlbumSummaryProvider._(argument: id, from: this);

  @override
  String toString() => r'albumSummaryProvider';
}

/// One artist, or null once they have left the library.

@ProviderFor(artistSummary)
final artistSummaryProvider = ArtistSummaryFamily._();

/// One artist, or null once they have left the library.

final class ArtistSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<ArtistSummary?>,
          ArtistSummary?,
          Stream<ArtistSummary?>
        >
    with $FutureModifier<ArtistSummary?>, $StreamProvider<ArtistSummary?> {
  /// One artist, or null once they have left the library.
  ArtistSummaryProvider._({
    required ArtistSummaryFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'artistSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$artistSummaryHash();

  @override
  String toString() {
    return r'artistSummaryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<ArtistSummary?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<ArtistSummary?> create(Ref ref) {
    final argument = this.argument as int;
    return artistSummary(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ArtistSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$artistSummaryHash() => r'f1178428fc5b7e4893a43159ee2b4ea08dd0d344';

/// One artist, or null once they have left the library.

final class ArtistSummaryFamily extends $Family
    with $FunctionalFamilyOverride<Stream<ArtistSummary?>, int> {
  ArtistSummaryFamily._()
    : super(
        retry: null,
        name: r'artistSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One artist, or null once they have left the library.

  ArtistSummaryProvider call(int id) =>
      ArtistSummaryProvider._(argument: id, from: this);

  @override
  String toString() => r'artistSummaryProvider';
}

/// An artist's albums.

@ProviderFor(artistAlbums)
final artistAlbumsProvider = ArtistAlbumsFamily._();

/// An artist's albums.

final class ArtistAlbumsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AlbumSummary>>,
          List<AlbumSummary>,
          Stream<List<AlbumSummary>>
        >
    with
        $FutureModifier<List<AlbumSummary>>,
        $StreamProvider<List<AlbumSummary>> {
  /// An artist's albums.
  ArtistAlbumsProvider._({
    required ArtistAlbumsFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'artistAlbumsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$artistAlbumsHash();

  @override
  String toString() {
    return r'artistAlbumsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<AlbumSummary>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<AlbumSummary>> create(Ref ref) {
    final argument = this.argument as int;
    return artistAlbums(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ArtistAlbumsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$artistAlbumsHash() => r'348ca6687870c8c5e30e94ad3ca2b209be795788';

/// An artist's albums.

final class ArtistAlbumsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<AlbumSummary>>, int> {
  ArtistAlbumsFamily._()
    : super(
        retry: null,
        name: r'artistAlbumsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// An artist's albums.

  ArtistAlbumsProvider call(int id) =>
      ArtistAlbumsProvider._(argument: id, from: this);

  @override
  String toString() => r'artistAlbumsProvider';
}

/// Library actions the screens call, so widgets need no services.

@ProviderFor(LibraryActions)
final libraryActionsProvider = LibraryActionsProvider._();

/// Library actions the screens call, so widgets need no services.
final class LibraryActionsProvider
    extends $NotifierProvider<LibraryActions, void> {
  /// Library actions the screens call, so widgets need no services.
  LibraryActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryActionsHash();

  @$internal
  @override
  LibraryActions create() => LibraryActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$libraryActionsHash() => r'cf620ee85e298bea94f756e3f7bfc0a5ce5bd62f';

/// Library actions the screens call, so widgets need no services.

abstract class _$LibraryActions extends $Notifier<void> {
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

/// The music search in effect (docs/07 — Search, Ctrl+F). [type] waits
/// [searchDebounce] after the last key press, so typing a word searches
/// once rather than once per letter. Emptying the box takes effect at once.

@ProviderFor(MusicSearch)
final musicSearchProvider = MusicSearchProvider._();

/// The music search in effect (docs/07 — Search, Ctrl+F). [type] waits
/// [searchDebounce] after the last key press, so typing a word searches
/// once rather than once per letter. Emptying the box takes effect at once.
final class MusicSearchProvider extends $NotifierProvider<MusicSearch, String> {
  /// The music search in effect (docs/07 — Search, Ctrl+F). [type] waits
  /// [searchDebounce] after the last key press, so typing a word searches
  /// once rather than once per letter. Emptying the box takes effect at once.
  MusicSearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSearchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSearchHash();

  @$internal
  @override
  MusicSearch create() => MusicSearch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$musicSearchHash() => r'af1a8c733655ed404c267f8e031c72a5e3e253a2';

/// The music search in effect (docs/07 — Search, Ctrl+F). [type] waits
/// [searchDebounce] after the last key press, so typing a word searches
/// once rather than once per letter. Emptying the box takes effect at once.

abstract class _$MusicSearch extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
