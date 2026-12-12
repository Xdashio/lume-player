// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recent_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Shows the system file manager; tests override it.

@ProviderFor(fileManager)
final fileManagerProvider = FileManagerProvider._();

/// Shows the system file manager; tests override it.

final class FileManagerProvider
    extends $FunctionalProvider<FileManager, FileManager, FileManager>
    with $Provider<FileManager> {
  /// Shows the system file manager; tests override it.
  FileManagerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fileManagerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fileManagerHash();

  @$internal
  @override
  $ProviderElement<FileManager> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FileManager create(Ref ref) {
    return fileManager(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FileManager value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FileManager>(value),
    );
  }
}

String _$fileManagerHash() => r'c740050495059fe56309cf6d9a678e90e6aaccd7';

/// Home's Recent list, newest first, kept up to date.

@ProviderFor(RecentController)
final recentControllerProvider = RecentControllerProvider._();

/// Home's Recent list, newest first, kept up to date.
final class RecentControllerProvider
    extends $StreamNotifierProvider<RecentController, List<RecentVideo>> {
  /// Home's Recent list, newest first, kept up to date.
  RecentControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentControllerHash();

  @$internal
  @override
  RecentController create() => RecentController();
}

String _$recentControllerHash() => r'a82597dc8981c65e0a1b9cd2755b5452a81295d7';

/// Home's Recent list, newest first, kept up to date.

abstract class _$RecentController extends $StreamNotifier<List<RecentVideo>> {
  Stream<List<RecentVideo>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<RecentVideo>>, List<RecentVideo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<RecentVideo>>, List<RecentVideo>>,
              AsyncValue<List<RecentVideo>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
