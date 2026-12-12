// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tool_locator.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Tool locator for the running app.

@ProviderFor(toolLocator)
final toolLocatorProvider = ToolLocatorProvider._();

/// Tool locator for the running app.

final class ToolLocatorProvider
    extends $FunctionalProvider<ToolLocator, ToolLocator, ToolLocator>
    with $Provider<ToolLocator> {
  /// Tool locator for the running app.
  ToolLocatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'toolLocatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$toolLocatorHash();

  @$internal
  @override
  $ProviderElement<ToolLocator> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ToolLocator create(Ref ref) {
    return toolLocator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ToolLocator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ToolLocator>(value),
    );
  }
}

String _$toolLocatorHash() => r'ed5918fc62fb58e65a5d7227ed9295f6615306cc';
