// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'logging_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Reactive Riverpod controller for logging.

@ProviderFor(loggingService)
final loggingServiceProvider = LoggingServiceProvider._();

/// Reactive Riverpod controller for logging.

final class LoggingServiceProvider
    extends $FunctionalProvider<LoggingService, LoggingService, LoggingService>
    with $Provider<LoggingService> {
  /// Reactive Riverpod controller for logging.
  LoggingServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loggingServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loggingServiceHash();

  @$internal
  @override
  $ProviderElement<LoggingService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LoggingService create(Ref ref) {
    return loggingService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LoggingService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LoggingService>(value),
    );
  }
}

String _$loggingServiceHash() => r'28ab82c66eafa8cf0d639d0d13ef09dfd472250b';
