import 'package:freezed_annotation/freezed_annotation.dart';

part 'errors.freezed.dart';

/// Machine-readable error categories (docs/02-ARCHITECTURE.md).
enum LumeErrorCode {
  fileNotFound,
  unsupportedFormat,
  network,
  unauthorized,
  missingApiKey,
  rateLimited,
  quotaExceeded,
  syncFailed,
  toolMissing,
  cancelled,
  noSubtitleSelected,
  database,
  invalidSetting,
  unknown,
}

/// Domain/service error value returned inside `Result`.
@freezed
abstract class LumeError with _$LumeError {
  const factory LumeError({
    required LumeErrorCode code,
    required String message,
    Object? cause,
  }) = _LumeError;
}
