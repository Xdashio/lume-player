// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'open_files_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The system file dialog. Override with a fake in tests.

@ProviderFor(filePicker)
final filePickerProvider = FilePickerProvider._();

/// The system file dialog. Override with a fake in tests.

final class FilePickerProvider
    extends $FunctionalProvider<FilePicker, FilePicker, FilePicker>
    with $Provider<FilePicker> {
  /// The system file dialog. Override with a fake in tests.
  FilePickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filePickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filePickerHash();

  @$internal
  @override
  $ProviderElement<FilePicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FilePicker create(Ref ref) {
    return filePicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FilePicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FilePicker>(value),
    );
  }
}

String _$filePickerHash() => r'a64f32e9daca2a11c759e2045c8f5cde042d50c2';

/// Turns paths from every source (picker, drop, command line, a second
/// launch) into playback (docs/01 V1, docs/07).
///
/// The state counts the times videos were opened. The app listens to it
/// and shows the player each time it goes up.

@ProviderFor(OpenFilesController)
final openFilesControllerProvider = OpenFilesControllerProvider._();

/// Turns paths from every source (picker, drop, command line, a second
/// launch) into playback (docs/01 V1, docs/07).
///
/// The state counts the times videos were opened. The app listens to it
/// and shows the player each time it goes up.
final class OpenFilesControllerProvider
    extends $NotifierProvider<OpenFilesController, int> {
  /// Turns paths from every source (picker, drop, command line, a second
  /// launch) into playback (docs/01 V1, docs/07).
  ///
  /// The state counts the times videos were opened. The app listens to it
  /// and shows the player each time it goes up.
  OpenFilesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openFilesControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openFilesControllerHash();

  @$internal
  @override
  OpenFilesController create() => OpenFilesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$openFilesControllerHash() =>
    r'd3cafeb672056edd2ac4cb2ff2fae8d003c8d167';

/// Turns paths from every source (picker, drop, command line, a second
/// launch) into playback (docs/01 V1, docs/07).
///
/// The state counts the times videos were opened. The app listens to it
/// and shows the player each time it goes up.

abstract class _$OpenFilesController extends $Notifier<int> {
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
