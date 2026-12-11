// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'errors.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LumeError {

 LumeErrorCode get code; String get message; Object? get cause;
/// Create a copy of LumeError
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LumeErrorCopyWith<LumeError> get copyWith => _$LumeErrorCopyWithImpl<LumeError>(this as LumeError, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LumeError;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LumeError&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.message, _this.message) || other.message == _this.message)&&const DeepCollectionEquality().equals(other.cause, _this.cause));
}


@override
int get hashCode {
  final _this = this as LumeError;
  return Object.hash(runtimeType,_this.code,_this.message,const DeepCollectionEquality().hash(_this.cause));
}

@override
String toString() {
  final _this = this as LumeError;
  return 'LumeError(code: ${_this.code}, message: ${_this.message}, cause: ${_this.cause})';
}


}

/// @nodoc
abstract mixin class $LumeErrorCopyWith<$Res>  {
  factory $LumeErrorCopyWith(LumeError value, $Res Function(LumeError) _then) = _$LumeErrorCopyWithImpl;
@useResult
$Res call({
 LumeErrorCode code, String message, Object? cause
});




}
/// @nodoc
class _$LumeErrorCopyWithImpl<$Res>
    implements $LumeErrorCopyWith<$Res> {
  _$LumeErrorCopyWithImpl(this._self, this._then);

  final LumeError _self;
  final $Res Function(LumeError) _then;

/// Create a copy of LumeError
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? message = null,Object? cause = freezed,}) {
  return _then(LumeError(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as LumeErrorCode,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,cause: freezed == cause ? _self.cause : cause ,
  ));
}

}


/// Adds pattern-matching-related methods to [LumeError].
extension LumeErrorPatterns on LumeError {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LumeError value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LumeError() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LumeError value)  $default,){
final _that = this;
switch (_that) {
case _LumeError():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LumeError value)?  $default,){
final _that = this;
switch (_that) {
case _LumeError() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LumeErrorCode code,  String message,  Object? cause)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LumeError() when $default != null:
return $default(_that.code,_that.message,_that.cause);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LumeErrorCode code,  String message,  Object? cause)  $default,) {final _that = this;
switch (_that) {
case _LumeError():
return $default(_that.code,_that.message,_that.cause);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LumeErrorCode code,  String message,  Object? cause)?  $default,) {final _that = this;
switch (_that) {
case _LumeError() when $default != null:
return $default(_that.code,_that.message,_that.cause);case _:
  return null;

}
}

}

/// @nodoc


class _LumeError implements LumeError {
  const _LumeError({required this.code, required this.message, this.cause});
  

@override final  LumeErrorCode code;
@override final  String message;
@override final  Object? cause;

/// Create a copy of LumeError
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LumeErrorCopyWith<_LumeError> get copyWith => __$LumeErrorCopyWithImpl<_LumeError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LumeError&&(identical(other.code, code) || other.code == code)&&(identical(other.message, message) || other.message == message)&&const DeepCollectionEquality().equals(other.cause, cause));
}


@override
int get hashCode {
    return Object.hash(runtimeType,code,message,const DeepCollectionEquality().hash(cause));
}

@override
String toString() {
    return 'LumeError(code: $code, message: $message, cause: $cause)';
}


}

/// @nodoc
abstract mixin class _$LumeErrorCopyWith<$Res> implements $LumeErrorCopyWith<$Res> {
  factory _$LumeErrorCopyWith(_LumeError value, $Res Function(_LumeError) _then) = __$LumeErrorCopyWithImpl;
@override @useResult
$Res call({
 LumeErrorCode code, String message, Object? cause
});




}
/// @nodoc
class __$LumeErrorCopyWithImpl<$Res>
    implements _$LumeErrorCopyWith<$Res> {
  __$LumeErrorCopyWithImpl(this._self, this._then);

  final _LumeError _self;
  final $Res Function(_LumeError) _then;

/// Create a copy of LumeError
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? message = null,Object? cause = freezed,}) {
  return _then(_LumeError(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as LumeErrorCode,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,cause: freezed == cause ? _self.cause : cause ,
  ));
}


}

// dart format on
