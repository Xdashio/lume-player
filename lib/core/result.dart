import 'package:freezed_annotation/freezed_annotation.dart';

part 'result.freezed.dart';

/// Discriminated union representing success [T] or failure [E].
@freezed
sealed class Result<T, E> with _$Result<T, E> {
  const Result._();

  const factory Result.success(T value) = Success<T, E>;
  const factory Result.failure(E error) = Failure<T, E>;

  bool get isSuccess => this is Success<T, E>;
  bool get isFailure => this is Failure<T, E>;

  T? get valueOrNull => switch (this) {
    Success(:final value) => value,
    Failure() => null,
  };

  E? get errorOrNull => switch (this) {
    Success() => null,
    Failure(:final error) => error,
  };
}
