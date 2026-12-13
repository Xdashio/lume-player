// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'output_delay_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(outputDelayStore)
final outputDelayStoreProvider = OutputDelayStoreProvider._();

final class OutputDelayStoreProvider
    extends
        $FunctionalProvider<
          OutputDelayStore,
          OutputDelayStore,
          OutputDelayStore
        >
    with $Provider<OutputDelayStore> {
  OutputDelayStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'outputDelayStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$outputDelayStoreHash();

  @$internal
  @override
  $ProviderElement<OutputDelayStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OutputDelayStore create(Ref ref) {
    return outputDelayStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OutputDelayStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OutputDelayStore>(value),
    );
  }
}

String _$outputDelayStoreHash() => r'ebc9278532740dbc82fa855a6ea30eed57a7c352';
