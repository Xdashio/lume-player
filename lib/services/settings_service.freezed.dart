// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'settings_service.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SubtitleStyleSetting {

 int get size; String get color; double get border; bool get box; String get bg; int get pos; bool get assOverride;
/// Create a copy of SubtitleStyleSetting
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubtitleStyleSettingCopyWith<SubtitleStyleSetting> get copyWith => _$SubtitleStyleSettingCopyWithImpl<SubtitleStyleSetting>(this as SubtitleStyleSetting, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SubtitleStyleSetting;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubtitleStyleSetting&&(identical(other.size, _this.size) || other.size == _this.size)&&(identical(other.color, _this.color) || other.color == _this.color)&&(identical(other.border, _this.border) || other.border == _this.border)&&(identical(other.box, _this.box) || other.box == _this.box)&&(identical(other.bg, _this.bg) || other.bg == _this.bg)&&(identical(other.pos, _this.pos) || other.pos == _this.pos)&&(identical(other.assOverride, _this.assOverride) || other.assOverride == _this.assOverride));
}


@override
int get hashCode {
  final _this = this as SubtitleStyleSetting;
  return Object.hash(runtimeType,_this.size,_this.color,_this.border,_this.box,_this.bg,_this.pos,_this.assOverride);
}

@override
String toString() {
  final _this = this as SubtitleStyleSetting;
  return 'SubtitleStyleSetting(size: ${_this.size}, color: ${_this.color}, border: ${_this.border}, box: ${_this.box}, bg: ${_this.bg}, pos: ${_this.pos}, assOverride: ${_this.assOverride})';
}


}

/// @nodoc
abstract mixin class $SubtitleStyleSettingCopyWith<$Res>  {
  factory $SubtitleStyleSettingCopyWith(SubtitleStyleSetting value, $Res Function(SubtitleStyleSetting) _then) = _$SubtitleStyleSettingCopyWithImpl;
@useResult
$Res call({
 int size, String color, double border, bool box, String bg, int pos, bool assOverride
});




}
/// @nodoc
class _$SubtitleStyleSettingCopyWithImpl<$Res>
    implements $SubtitleStyleSettingCopyWith<$Res> {
  _$SubtitleStyleSettingCopyWithImpl(this._self, this._then);

  final SubtitleStyleSetting _self;
  final $Res Function(SubtitleStyleSetting) _then;

/// Create a copy of SubtitleStyleSetting
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? size = null,Object? color = null,Object? border = null,Object? box = null,Object? bg = null,Object? pos = null,Object? assOverride = null,}) {
  return _then(SubtitleStyleSetting(
size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String,border: null == border ? _self.border : border // ignore: cast_nullable_to_non_nullable
as double,box: null == box ? _self.box : box // ignore: cast_nullable_to_non_nullable
as bool,bg: null == bg ? _self.bg : bg // ignore: cast_nullable_to_non_nullable
as String,pos: null == pos ? _self.pos : pos // ignore: cast_nullable_to_non_nullable
as int,assOverride: null == assOverride ? _self.assOverride : assOverride // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SubtitleStyleSetting].
extension SubtitleStyleSettingPatterns on SubtitleStyleSetting {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SubtitleStyleSetting value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SubtitleStyleSetting() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SubtitleStyleSetting value)  $default,){
final _that = this;
switch (_that) {
case _SubtitleStyleSetting():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SubtitleStyleSetting value)?  $default,){
final _that = this;
switch (_that) {
case _SubtitleStyleSetting() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int size,  String color,  double border,  bool box,  String bg,  int pos,  bool assOverride)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SubtitleStyleSetting() when $default != null:
return $default(_that.size,_that.color,_that.border,_that.box,_that.bg,_that.pos,_that.assOverride);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int size,  String color,  double border,  bool box,  String bg,  int pos,  bool assOverride)  $default,) {final _that = this;
switch (_that) {
case _SubtitleStyleSetting():
return $default(_that.size,_that.color,_that.border,_that.box,_that.bg,_that.pos,_that.assOverride);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int size,  String color,  double border,  bool box,  String bg,  int pos,  bool assOverride)?  $default,) {final _that = this;
switch (_that) {
case _SubtitleStyleSetting() when $default != null:
return $default(_that.size,_that.color,_that.border,_that.box,_that.bg,_that.pos,_that.assOverride);case _:
  return null;

}
}

}

/// @nodoc


class _SubtitleStyleSetting extends SubtitleStyleSetting {
  const _SubtitleStyleSetting({this.size = 46, this.color = '#FFFFFF', this.border = 0.0, this.box = true, this.bg = '#B3000000', this.pos = 95, this.assOverride = false}): super._();
  

@override@JsonKey() final  int size;
@override@JsonKey() final  String color;
@override@JsonKey() final  double border;
@override@JsonKey() final  bool box;
@override@JsonKey() final  String bg;
@override@JsonKey() final  int pos;
@override@JsonKey() final  bool assOverride;

/// Create a copy of SubtitleStyleSetting
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubtitleStyleSettingCopyWith<_SubtitleStyleSetting> get copyWith => __$SubtitleStyleSettingCopyWithImpl<_SubtitleStyleSetting>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubtitleStyleSetting&&(identical(other.size, size) || other.size == size)&&(identical(other.color, color) || other.color == color)&&(identical(other.border, border) || other.border == border)&&(identical(other.box, box) || other.box == box)&&(identical(other.bg, bg) || other.bg == bg)&&(identical(other.pos, pos) || other.pos == pos)&&(identical(other.assOverride, assOverride) || other.assOverride == assOverride));
}


@override
int get hashCode {
    return Object.hash(runtimeType,size,color,border,box,bg,pos,assOverride);
}

@override
String toString() {
    return 'SubtitleStyleSetting(size: $size, color: $color, border: $border, box: $box, bg: $bg, pos: $pos, assOverride: $assOverride)';
}


}

/// @nodoc
abstract mixin class _$SubtitleStyleSettingCopyWith<$Res> implements $SubtitleStyleSettingCopyWith<$Res> {
  factory _$SubtitleStyleSettingCopyWith(_SubtitleStyleSetting value, $Res Function(_SubtitleStyleSetting) _then) = __$SubtitleStyleSettingCopyWithImpl;
@override @useResult
$Res call({
 int size, String color, double border, bool box, String bg, int pos, bool assOverride
});




}
/// @nodoc
class __$SubtitleStyleSettingCopyWithImpl<$Res>
    implements _$SubtitleStyleSettingCopyWith<$Res> {
  __$SubtitleStyleSettingCopyWithImpl(this._self, this._then);

  final _SubtitleStyleSetting _self;
  final $Res Function(_SubtitleStyleSetting) _then;

/// Create a copy of SubtitleStyleSetting
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? size = null,Object? color = null,Object? border = null,Object? box = null,Object? bg = null,Object? pos = null,Object? assOverride = null,}) {
  return _then(_SubtitleStyleSetting(
size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String,border: null == border ? _self.border : border // ignore: cast_nullable_to_non_nullable
as double,box: null == box ? _self.box : box // ignore: cast_nullable_to_non_nullable
as bool,bg: null == bg ? _self.bg : bg // ignore: cast_nullable_to_non_nullable
as String,pos: null == pos ? _self.pos : pos // ignore: cast_nullable_to_non_nullable
as int,assOverride: null == assOverride ? _self.assOverride : assOverride // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$MiniPlayerBounds {

 double get x; double get y; double get width; double get height;
/// Create a copy of MiniPlayerBounds
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MiniPlayerBoundsCopyWith<MiniPlayerBounds> get copyWith => _$MiniPlayerBoundsCopyWithImpl<MiniPlayerBounds>(this as MiniPlayerBounds, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MiniPlayerBounds;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MiniPlayerBounds&&(identical(other.x, _this.x) || other.x == _this.x)&&(identical(other.y, _this.y) || other.y == _this.y)&&(identical(other.width, _this.width) || other.width == _this.width)&&(identical(other.height, _this.height) || other.height == _this.height));
}


@override
int get hashCode {
  final _this = this as MiniPlayerBounds;
  return Object.hash(runtimeType,_this.x,_this.y,_this.width,_this.height);
}

@override
String toString() {
  final _this = this as MiniPlayerBounds;
  return 'MiniPlayerBounds(x: ${_this.x}, y: ${_this.y}, width: ${_this.width}, height: ${_this.height})';
}


}

/// @nodoc
abstract mixin class $MiniPlayerBoundsCopyWith<$Res>  {
  factory $MiniPlayerBoundsCopyWith(MiniPlayerBounds value, $Res Function(MiniPlayerBounds) _then) = _$MiniPlayerBoundsCopyWithImpl;
@useResult
$Res call({
 double x, double y, double width, double height
});




}
/// @nodoc
class _$MiniPlayerBoundsCopyWithImpl<$Res>
    implements $MiniPlayerBoundsCopyWith<$Res> {
  _$MiniPlayerBoundsCopyWithImpl(this._self, this._then);

  final MiniPlayerBounds _self;
  final $Res Function(MiniPlayerBounds) _then;

/// Create a copy of MiniPlayerBounds
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? x = null,Object? y = null,Object? width = null,Object? height = null,}) {
  return _then(MiniPlayerBounds(
x: null == x ? _self.x : x // ignore: cast_nullable_to_non_nullable
as double,y: null == y ? _self.y : y // ignore: cast_nullable_to_non_nullable
as double,width: null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as double,height: null == height ? _self.height : height // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [MiniPlayerBounds].
extension MiniPlayerBoundsPatterns on MiniPlayerBounds {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MiniPlayerBounds value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MiniPlayerBounds() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MiniPlayerBounds value)  $default,){
final _that = this;
switch (_that) {
case _MiniPlayerBounds():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MiniPlayerBounds value)?  $default,){
final _that = this;
switch (_that) {
case _MiniPlayerBounds() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double x,  double y,  double width,  double height)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MiniPlayerBounds() when $default != null:
return $default(_that.x,_that.y,_that.width,_that.height);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double x,  double y,  double width,  double height)  $default,) {final _that = this;
switch (_that) {
case _MiniPlayerBounds():
return $default(_that.x,_that.y,_that.width,_that.height);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double x,  double y,  double width,  double height)?  $default,) {final _that = this;
switch (_that) {
case _MiniPlayerBounds() when $default != null:
return $default(_that.x,_that.y,_that.width,_that.height);case _:
  return null;

}
}

}

/// @nodoc


class _MiniPlayerBounds extends MiniPlayerBounds {
  const _MiniPlayerBounds({required this.x, required this.y, required this.width, required this.height}): super._();
  

@override final  double x;
@override final  double y;
@override final  double width;
@override final  double height;

/// Create a copy of MiniPlayerBounds
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MiniPlayerBoundsCopyWith<_MiniPlayerBounds> get copyWith => __$MiniPlayerBoundsCopyWithImpl<_MiniPlayerBounds>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MiniPlayerBounds&&(identical(other.x, x) || other.x == x)&&(identical(other.y, y) || other.y == y)&&(identical(other.width, width) || other.width == width)&&(identical(other.height, height) || other.height == height));
}


@override
int get hashCode {
    return Object.hash(runtimeType,x,y,width,height);
}

@override
String toString() {
    return 'MiniPlayerBounds(x: $x, y: $y, width: $width, height: $height)';
}


}

/// @nodoc
abstract mixin class _$MiniPlayerBoundsCopyWith<$Res> implements $MiniPlayerBoundsCopyWith<$Res> {
  factory _$MiniPlayerBoundsCopyWith(_MiniPlayerBounds value, $Res Function(_MiniPlayerBounds) _then) = __$MiniPlayerBoundsCopyWithImpl;
@override @useResult
$Res call({
 double x, double y, double width, double height
});




}
/// @nodoc
class __$MiniPlayerBoundsCopyWithImpl<$Res>
    implements _$MiniPlayerBoundsCopyWith<$Res> {
  __$MiniPlayerBoundsCopyWithImpl(this._self, this._then);

  final _MiniPlayerBounds _self;
  final $Res Function(_MiniPlayerBounds) _then;

/// Create a copy of MiniPlayerBounds
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? x = null,Object? y = null,Object? width = null,Object? height = null,}) {
  return _then(_MiniPlayerBounds(
x: null == x ? _self.x : x // ignore: cast_nullable_to_non_nullable
as double,y: null == y ? _self.y : y // ignore: cast_nullable_to_non_nullable
as double,width: null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as double,height: null == height ? _self.height : height // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc
mixin _$AppSettings {

 double get defaultSpeed; String get hwdec; int get volume; int get volumeMax; int get seekStepS; String get resume; bool get subsEnabled; List<String> get subsPreferredLangs; SubtitleStyleSetting get subsStyle; bool get subsAutoLoadSidecar; List<String> get audioPreferredLangs; String get audioDevice; bool get musicGapless; String get musicReplayGain; bool get eqEnabled; String get eqPreset; List<double> get eqBands; double get eqPreamp; String get themeMode; double get sidebarWidth; bool get sidebarCollapsed; double get rightPanelWidth; MiniPlayerBounds? get miniPlayerBounds; String? get openSubtitlesUsername;
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSettingsCopyWith<AppSettings> get copyWith => _$AppSettingsCopyWithImpl<AppSettings>(this as AppSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AppSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSettings&&(identical(other.defaultSpeed, _this.defaultSpeed) || other.defaultSpeed == _this.defaultSpeed)&&(identical(other.hwdec, _this.hwdec) || other.hwdec == _this.hwdec)&&(identical(other.volume, _this.volume) || other.volume == _this.volume)&&(identical(other.volumeMax, _this.volumeMax) || other.volumeMax == _this.volumeMax)&&(identical(other.seekStepS, _this.seekStepS) || other.seekStepS == _this.seekStepS)&&(identical(other.resume, _this.resume) || other.resume == _this.resume)&&(identical(other.subsEnabled, _this.subsEnabled) || other.subsEnabled == _this.subsEnabled)&&const DeepCollectionEquality().equals(other.subsPreferredLangs, _this.subsPreferredLangs)&&(identical(other.subsStyle, _this.subsStyle) || other.subsStyle == _this.subsStyle)&&(identical(other.subsAutoLoadSidecar, _this.subsAutoLoadSidecar) || other.subsAutoLoadSidecar == _this.subsAutoLoadSidecar)&&const DeepCollectionEquality().equals(other.audioPreferredLangs, _this.audioPreferredLangs)&&(identical(other.audioDevice, _this.audioDevice) || other.audioDevice == _this.audioDevice)&&(identical(other.musicGapless, _this.musicGapless) || other.musicGapless == _this.musicGapless)&&(identical(other.musicReplayGain, _this.musicReplayGain) || other.musicReplayGain == _this.musicReplayGain)&&(identical(other.eqEnabled, _this.eqEnabled) || other.eqEnabled == _this.eqEnabled)&&(identical(other.eqPreset, _this.eqPreset) || other.eqPreset == _this.eqPreset)&&const DeepCollectionEquality().equals(other.eqBands, _this.eqBands)&&(identical(other.eqPreamp, _this.eqPreamp) || other.eqPreamp == _this.eqPreamp)&&(identical(other.themeMode, _this.themeMode) || other.themeMode == _this.themeMode)&&(identical(other.sidebarWidth, _this.sidebarWidth) || other.sidebarWidth == _this.sidebarWidth)&&(identical(other.sidebarCollapsed, _this.sidebarCollapsed) || other.sidebarCollapsed == _this.sidebarCollapsed)&&(identical(other.rightPanelWidth, _this.rightPanelWidth) || other.rightPanelWidth == _this.rightPanelWidth)&&(identical(other.miniPlayerBounds, _this.miniPlayerBounds) || other.miniPlayerBounds == _this.miniPlayerBounds)&&(identical(other.openSubtitlesUsername, _this.openSubtitlesUsername) || other.openSubtitlesUsername == _this.openSubtitlesUsername));
}


@override
int get hashCode {
  final _this = this as AppSettings;
  return Object.hashAll([runtimeType,_this.defaultSpeed,_this.hwdec,_this.volume,_this.volumeMax,_this.seekStepS,_this.resume,_this.subsEnabled,const DeepCollectionEquality().hash(_this.subsPreferredLangs),_this.subsStyle,_this.subsAutoLoadSidecar,const DeepCollectionEquality().hash(_this.audioPreferredLangs),_this.audioDevice,_this.musicGapless,_this.musicReplayGain,_this.eqEnabled,_this.eqPreset,const DeepCollectionEquality().hash(_this.eqBands),_this.eqPreamp,_this.themeMode,_this.sidebarWidth,_this.sidebarCollapsed,_this.rightPanelWidth,_this.miniPlayerBounds,_this.openSubtitlesUsername]);
}

@override
String toString() {
  final _this = this as AppSettings;
  return 'AppSettings(defaultSpeed: ${_this.defaultSpeed}, hwdec: ${_this.hwdec}, volume: ${_this.volume}, volumeMax: ${_this.volumeMax}, seekStepS: ${_this.seekStepS}, resume: ${_this.resume}, subsEnabled: ${_this.subsEnabled}, subsPreferredLangs: ${_this.subsPreferredLangs}, subsStyle: ${_this.subsStyle}, subsAutoLoadSidecar: ${_this.subsAutoLoadSidecar}, audioPreferredLangs: ${_this.audioPreferredLangs}, audioDevice: ${_this.audioDevice}, musicGapless: ${_this.musicGapless}, musicReplayGain: ${_this.musicReplayGain}, eqEnabled: ${_this.eqEnabled}, eqPreset: ${_this.eqPreset}, eqBands: ${_this.eqBands}, eqPreamp: ${_this.eqPreamp}, themeMode: ${_this.themeMode}, sidebarWidth: ${_this.sidebarWidth}, sidebarCollapsed: ${_this.sidebarCollapsed}, rightPanelWidth: ${_this.rightPanelWidth}, miniPlayerBounds: ${_this.miniPlayerBounds}, openSubtitlesUsername: ${_this.openSubtitlesUsername})';
}


}

/// @nodoc
abstract mixin class $AppSettingsCopyWith<$Res>  {
  factory $AppSettingsCopyWith(AppSettings value, $Res Function(AppSettings) _then) = _$AppSettingsCopyWithImpl;
@useResult
$Res call({
 double defaultSpeed, String hwdec, int volume, int volumeMax, int seekStepS, String resume, bool subsEnabled, List<String> subsPreferredLangs, SubtitleStyleSetting subsStyle, bool subsAutoLoadSidecar, List<String> audioPreferredLangs, String audioDevice, bool musicGapless, String musicReplayGain, bool eqEnabled, String eqPreset, List<double> eqBands, double eqPreamp, String themeMode, double sidebarWidth, bool sidebarCollapsed, double rightPanelWidth, MiniPlayerBounds? miniPlayerBounds, String? openSubtitlesUsername
});


$SubtitleStyleSettingCopyWith<$Res> get subsStyle;$MiniPlayerBoundsCopyWith<$Res>? get miniPlayerBounds;

}
/// @nodoc
class _$AppSettingsCopyWithImpl<$Res>
    implements $AppSettingsCopyWith<$Res> {
  _$AppSettingsCopyWithImpl(this._self, this._then);

  final AppSettings _self;
  final $Res Function(AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? defaultSpeed = null,Object? hwdec = null,Object? volume = null,Object? volumeMax = null,Object? seekStepS = null,Object? resume = null,Object? subsEnabled = null,Object? subsPreferredLangs = null,Object? subsStyle = null,Object? subsAutoLoadSidecar = null,Object? audioPreferredLangs = null,Object? audioDevice = null,Object? musicGapless = null,Object? musicReplayGain = null,Object? eqEnabled = null,Object? eqPreset = null,Object? eqBands = null,Object? eqPreamp = null,Object? themeMode = null,Object? sidebarWidth = null,Object? sidebarCollapsed = null,Object? rightPanelWidth = null,Object? miniPlayerBounds = freezed,Object? openSubtitlesUsername = freezed,}) {
  return _then(AppSettings(
defaultSpeed: null == defaultSpeed ? _self.defaultSpeed : defaultSpeed // ignore: cast_nullable_to_non_nullable
as double,hwdec: null == hwdec ? _self.hwdec : hwdec // ignore: cast_nullable_to_non_nullable
as String,volume: null == volume ? _self.volume : volume // ignore: cast_nullable_to_non_nullable
as int,volumeMax: null == volumeMax ? _self.volumeMax : volumeMax // ignore: cast_nullable_to_non_nullable
as int,seekStepS: null == seekStepS ? _self.seekStepS : seekStepS // ignore: cast_nullable_to_non_nullable
as int,resume: null == resume ? _self.resume : resume // ignore: cast_nullable_to_non_nullable
as String,subsEnabled: null == subsEnabled ? _self.subsEnabled : subsEnabled // ignore: cast_nullable_to_non_nullable
as bool,subsPreferredLangs: null == subsPreferredLangs ? _self.subsPreferredLangs : subsPreferredLangs // ignore: cast_nullable_to_non_nullable
as List<String>,subsStyle: null == subsStyle ? _self.subsStyle : subsStyle // ignore: cast_nullable_to_non_nullable
as SubtitleStyleSetting,subsAutoLoadSidecar: null == subsAutoLoadSidecar ? _self.subsAutoLoadSidecar : subsAutoLoadSidecar // ignore: cast_nullable_to_non_nullable
as bool,audioPreferredLangs: null == audioPreferredLangs ? _self.audioPreferredLangs : audioPreferredLangs // ignore: cast_nullable_to_non_nullable
as List<String>,audioDevice: null == audioDevice ? _self.audioDevice : audioDevice // ignore: cast_nullable_to_non_nullable
as String,musicGapless: null == musicGapless ? _self.musicGapless : musicGapless // ignore: cast_nullable_to_non_nullable
as bool,musicReplayGain: null == musicReplayGain ? _self.musicReplayGain : musicReplayGain // ignore: cast_nullable_to_non_nullable
as String,eqEnabled: null == eqEnabled ? _self.eqEnabled : eqEnabled // ignore: cast_nullable_to_non_nullable
as bool,eqPreset: null == eqPreset ? _self.eqPreset : eqPreset // ignore: cast_nullable_to_non_nullable
as String,eqBands: null == eqBands ? _self.eqBands : eqBands // ignore: cast_nullable_to_non_nullable
as List<double>,eqPreamp: null == eqPreamp ? _self.eqPreamp : eqPreamp // ignore: cast_nullable_to_non_nullable
as double,themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as String,sidebarWidth: null == sidebarWidth ? _self.sidebarWidth : sidebarWidth // ignore: cast_nullable_to_non_nullable
as double,sidebarCollapsed: null == sidebarCollapsed ? _self.sidebarCollapsed : sidebarCollapsed // ignore: cast_nullable_to_non_nullable
as bool,rightPanelWidth: null == rightPanelWidth ? _self.rightPanelWidth : rightPanelWidth // ignore: cast_nullable_to_non_nullable
as double,miniPlayerBounds: freezed == miniPlayerBounds ? _self.miniPlayerBounds : miniPlayerBounds // ignore: cast_nullable_to_non_nullable
as MiniPlayerBounds?,openSubtitlesUsername: freezed == openSubtitlesUsername ? _self.openSubtitlesUsername : openSubtitlesUsername // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SubtitleStyleSettingCopyWith<$Res> get subsStyle {
  
  return $SubtitleStyleSettingCopyWith<$Res>(_self.subsStyle, (value) {
    return _then(_self.copyWith(subsStyle: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MiniPlayerBoundsCopyWith<$Res>? get miniPlayerBounds {
    if (_self.miniPlayerBounds == null) {
    return null;
  }

  return $MiniPlayerBoundsCopyWith<$Res>(_self.miniPlayerBounds!, (value) {
    return _then(_self.copyWith(miniPlayerBounds: value));
  });
}
}


/// Adds pattern-matching-related methods to [AppSettings].
extension AppSettingsPatterns on AppSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppSettings value)  $default,){
final _that = this;
switch (_that) {
case _AppSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppSettings value)?  $default,){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double defaultSpeed,  String hwdec,  int volume,  int volumeMax,  int seekStepS,  String resume,  bool subsEnabled,  List<String> subsPreferredLangs,  SubtitleStyleSetting subsStyle,  bool subsAutoLoadSidecar,  List<String> audioPreferredLangs,  String audioDevice,  bool musicGapless,  String musicReplayGain,  bool eqEnabled,  String eqPreset,  List<double> eqBands,  double eqPreamp,  String themeMode,  double sidebarWidth,  bool sidebarCollapsed,  double rightPanelWidth,  MiniPlayerBounds? miniPlayerBounds,  String? openSubtitlesUsername)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.defaultSpeed,_that.hwdec,_that.volume,_that.volumeMax,_that.seekStepS,_that.resume,_that.subsEnabled,_that.subsPreferredLangs,_that.subsStyle,_that.subsAutoLoadSidecar,_that.audioPreferredLangs,_that.audioDevice,_that.musicGapless,_that.musicReplayGain,_that.eqEnabled,_that.eqPreset,_that.eqBands,_that.eqPreamp,_that.themeMode,_that.sidebarWidth,_that.sidebarCollapsed,_that.rightPanelWidth,_that.miniPlayerBounds,_that.openSubtitlesUsername);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double defaultSpeed,  String hwdec,  int volume,  int volumeMax,  int seekStepS,  String resume,  bool subsEnabled,  List<String> subsPreferredLangs,  SubtitleStyleSetting subsStyle,  bool subsAutoLoadSidecar,  List<String> audioPreferredLangs,  String audioDevice,  bool musicGapless,  String musicReplayGain,  bool eqEnabled,  String eqPreset,  List<double> eqBands,  double eqPreamp,  String themeMode,  double sidebarWidth,  bool sidebarCollapsed,  double rightPanelWidth,  MiniPlayerBounds? miniPlayerBounds,  String? openSubtitlesUsername)  $default,) {final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that.defaultSpeed,_that.hwdec,_that.volume,_that.volumeMax,_that.seekStepS,_that.resume,_that.subsEnabled,_that.subsPreferredLangs,_that.subsStyle,_that.subsAutoLoadSidecar,_that.audioPreferredLangs,_that.audioDevice,_that.musicGapless,_that.musicReplayGain,_that.eqEnabled,_that.eqPreset,_that.eqBands,_that.eqPreamp,_that.themeMode,_that.sidebarWidth,_that.sidebarCollapsed,_that.rightPanelWidth,_that.miniPlayerBounds,_that.openSubtitlesUsername);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double defaultSpeed,  String hwdec,  int volume,  int volumeMax,  int seekStepS,  String resume,  bool subsEnabled,  List<String> subsPreferredLangs,  SubtitleStyleSetting subsStyle,  bool subsAutoLoadSidecar,  List<String> audioPreferredLangs,  String audioDevice,  bool musicGapless,  String musicReplayGain,  bool eqEnabled,  String eqPreset,  List<double> eqBands,  double eqPreamp,  String themeMode,  double sidebarWidth,  bool sidebarCollapsed,  double rightPanelWidth,  MiniPlayerBounds? miniPlayerBounds,  String? openSubtitlesUsername)?  $default,) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.defaultSpeed,_that.hwdec,_that.volume,_that.volumeMax,_that.seekStepS,_that.resume,_that.subsEnabled,_that.subsPreferredLangs,_that.subsStyle,_that.subsAutoLoadSidecar,_that.audioPreferredLangs,_that.audioDevice,_that.musicGapless,_that.musicReplayGain,_that.eqEnabled,_that.eqPreset,_that.eqBands,_that.eqPreamp,_that.themeMode,_that.sidebarWidth,_that.sidebarCollapsed,_that.rightPanelWidth,_that.miniPlayerBounds,_that.openSubtitlesUsername);case _:
  return null;

}
}

}

/// @nodoc


class _AppSettings implements AppSettings {
  const _AppSettings({this.defaultSpeed = 1.0, this.hwdec = 'auto-safe', this.volume = 100, this.volumeMax = 600, this.seekStepS = 10, this.resume = 'ask', this.subsEnabled = true,  List<String> subsPreferredLangs = const ['en'], this.subsStyle = const SubtitleStyleSetting(), this.subsAutoLoadSidecar = true,  List<String> audioPreferredLangs = const ['en'], this.audioDevice = 'auto', this.musicGapless = true, this.musicReplayGain = 'album', this.eqEnabled = false, this.eqPreset = 'Flat',  List<double> eqBands = const [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], this.eqPreamp = 0.0, this.themeMode = 'system', this.sidebarWidth = 232.0, this.sidebarCollapsed = false, this.rightPanelWidth = 340.0, this.miniPlayerBounds, this.openSubtitlesUsername}): _subsPreferredLangs = subsPreferredLangs,_audioPreferredLangs = audioPreferredLangs,_eqBands = eqBands;
  

@override@JsonKey() final  double defaultSpeed;
@override@JsonKey() final  String hwdec;
@override@JsonKey() final  int volume;
@override@JsonKey() final  int volumeMax;
@override@JsonKey() final  int seekStepS;
@override@JsonKey() final  String resume;
@override@JsonKey() final  bool subsEnabled;
 final  List<String> _subsPreferredLangs;
@override@JsonKey() List<String> get subsPreferredLangs {
  if (_subsPreferredLangs is EqualUnmodifiableListView) return _subsPreferredLangs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_subsPreferredLangs);
}

@override@JsonKey() final  SubtitleStyleSetting subsStyle;
@override@JsonKey() final  bool subsAutoLoadSidecar;
 final  List<String> _audioPreferredLangs;
@override@JsonKey() List<String> get audioPreferredLangs {
  if (_audioPreferredLangs is EqualUnmodifiableListView) return _audioPreferredLangs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_audioPreferredLangs);
}

@override@JsonKey() final  String audioDevice;
@override@JsonKey() final  bool musicGapless;
@override@JsonKey() final  String musicReplayGain;
@override@JsonKey() final  bool eqEnabled;
@override@JsonKey() final  String eqPreset;
 final  List<double> _eqBands;
@override@JsonKey() List<double> get eqBands {
  if (_eqBands is EqualUnmodifiableListView) return _eqBands;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_eqBands);
}

@override@JsonKey() final  double eqPreamp;
@override@JsonKey() final  String themeMode;
@override@JsonKey() final  double sidebarWidth;
@override@JsonKey() final  bool sidebarCollapsed;
@override@JsonKey() final  double rightPanelWidth;
@override final  MiniPlayerBounds? miniPlayerBounds;
@override final  String? openSubtitlesUsername;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSettingsCopyWith<_AppSettings> get copyWith => __$AppSettingsCopyWithImpl<_AppSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSettings&&(identical(other.defaultSpeed, defaultSpeed) || other.defaultSpeed == defaultSpeed)&&(identical(other.hwdec, hwdec) || other.hwdec == hwdec)&&(identical(other.volume, volume) || other.volume == volume)&&(identical(other.volumeMax, volumeMax) || other.volumeMax == volumeMax)&&(identical(other.seekStepS, seekStepS) || other.seekStepS == seekStepS)&&(identical(other.resume, resume) || other.resume == resume)&&(identical(other.subsEnabled, subsEnabled) || other.subsEnabled == subsEnabled)&&const DeepCollectionEquality().equals(other.subsPreferredLangs, _subsPreferredLangs)&&(identical(other.subsStyle, subsStyle) || other.subsStyle == subsStyle)&&(identical(other.subsAutoLoadSidecar, subsAutoLoadSidecar) || other.subsAutoLoadSidecar == subsAutoLoadSidecar)&&const DeepCollectionEquality().equals(other.audioPreferredLangs, _audioPreferredLangs)&&(identical(other.audioDevice, audioDevice) || other.audioDevice == audioDevice)&&(identical(other.musicGapless, musicGapless) || other.musicGapless == musicGapless)&&(identical(other.musicReplayGain, musicReplayGain) || other.musicReplayGain == musicReplayGain)&&(identical(other.eqEnabled, eqEnabled) || other.eqEnabled == eqEnabled)&&(identical(other.eqPreset, eqPreset) || other.eqPreset == eqPreset)&&const DeepCollectionEquality().equals(other.eqBands, _eqBands)&&(identical(other.eqPreamp, eqPreamp) || other.eqPreamp == eqPreamp)&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.sidebarWidth, sidebarWidth) || other.sidebarWidth == sidebarWidth)&&(identical(other.sidebarCollapsed, sidebarCollapsed) || other.sidebarCollapsed == sidebarCollapsed)&&(identical(other.rightPanelWidth, rightPanelWidth) || other.rightPanelWidth == rightPanelWidth)&&(identical(other.miniPlayerBounds, miniPlayerBounds) || other.miniPlayerBounds == miniPlayerBounds)&&(identical(other.openSubtitlesUsername, openSubtitlesUsername) || other.openSubtitlesUsername == openSubtitlesUsername));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,defaultSpeed,hwdec,volume,volumeMax,seekStepS,resume,subsEnabled,const DeepCollectionEquality().hash(_subsPreferredLangs),subsStyle,subsAutoLoadSidecar,const DeepCollectionEquality().hash(_audioPreferredLangs),audioDevice,musicGapless,musicReplayGain,eqEnabled,eqPreset,const DeepCollectionEquality().hash(_eqBands),eqPreamp,themeMode,sidebarWidth,sidebarCollapsed,rightPanelWidth,miniPlayerBounds,openSubtitlesUsername]);
}

@override
String toString() {
    return 'AppSettings(defaultSpeed: $defaultSpeed, hwdec: $hwdec, volume: $volume, volumeMax: $volumeMax, seekStepS: $seekStepS, resume: $resume, subsEnabled: $subsEnabled, subsPreferredLangs: $subsPreferredLangs, subsStyle: $subsStyle, subsAutoLoadSidecar: $subsAutoLoadSidecar, audioPreferredLangs: $audioPreferredLangs, audioDevice: $audioDevice, musicGapless: $musicGapless, musicReplayGain: $musicReplayGain, eqEnabled: $eqEnabled, eqPreset: $eqPreset, eqBands: $eqBands, eqPreamp: $eqPreamp, themeMode: $themeMode, sidebarWidth: $sidebarWidth, sidebarCollapsed: $sidebarCollapsed, rightPanelWidth: $rightPanelWidth, miniPlayerBounds: $miniPlayerBounds, openSubtitlesUsername: $openSubtitlesUsername)';
}


}

/// @nodoc
abstract mixin class _$AppSettingsCopyWith<$Res> implements $AppSettingsCopyWith<$Res> {
  factory _$AppSettingsCopyWith(_AppSettings value, $Res Function(_AppSettings) _then) = __$AppSettingsCopyWithImpl;
@override @useResult
$Res call({
 double defaultSpeed, String hwdec, int volume, int volumeMax, int seekStepS, String resume, bool subsEnabled, List<String> subsPreferredLangs, SubtitleStyleSetting subsStyle, bool subsAutoLoadSidecar, List<String> audioPreferredLangs, String audioDevice, bool musicGapless, String musicReplayGain, bool eqEnabled, String eqPreset, List<double> eqBands, double eqPreamp, String themeMode, double sidebarWidth, bool sidebarCollapsed, double rightPanelWidth, MiniPlayerBounds? miniPlayerBounds, String? openSubtitlesUsername
});


@override $SubtitleStyleSettingCopyWith<$Res> get subsStyle;@override $MiniPlayerBoundsCopyWith<$Res>? get miniPlayerBounds;

}
/// @nodoc
class __$AppSettingsCopyWithImpl<$Res>
    implements _$AppSettingsCopyWith<$Res> {
  __$AppSettingsCopyWithImpl(this._self, this._then);

  final _AppSettings _self;
  final $Res Function(_AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? defaultSpeed = null,Object? hwdec = null,Object? volume = null,Object? volumeMax = null,Object? seekStepS = null,Object? resume = null,Object? subsEnabled = null,Object? subsPreferredLangs = null,Object? subsStyle = null,Object? subsAutoLoadSidecar = null,Object? audioPreferredLangs = null,Object? audioDevice = null,Object? musicGapless = null,Object? musicReplayGain = null,Object? eqEnabled = null,Object? eqPreset = null,Object? eqBands = null,Object? eqPreamp = null,Object? themeMode = null,Object? sidebarWidth = null,Object? sidebarCollapsed = null,Object? rightPanelWidth = null,Object? miniPlayerBounds = freezed,Object? openSubtitlesUsername = freezed,}) {
  return _then(_AppSettings(
defaultSpeed: null == defaultSpeed ? _self.defaultSpeed : defaultSpeed // ignore: cast_nullable_to_non_nullable
as double,hwdec: null == hwdec ? _self.hwdec : hwdec // ignore: cast_nullable_to_non_nullable
as String,volume: null == volume ? _self.volume : volume // ignore: cast_nullable_to_non_nullable
as int,volumeMax: null == volumeMax ? _self.volumeMax : volumeMax // ignore: cast_nullable_to_non_nullable
as int,seekStepS: null == seekStepS ? _self.seekStepS : seekStepS // ignore: cast_nullable_to_non_nullable
as int,resume: null == resume ? _self.resume : resume // ignore: cast_nullable_to_non_nullable
as String,subsEnabled: null == subsEnabled ? _self.subsEnabled : subsEnabled // ignore: cast_nullable_to_non_nullable
as bool,subsPreferredLangs: null == subsPreferredLangs ? _self._subsPreferredLangs : subsPreferredLangs // ignore: cast_nullable_to_non_nullable
as List<String>,subsStyle: null == subsStyle ? _self.subsStyle : subsStyle // ignore: cast_nullable_to_non_nullable
as SubtitleStyleSetting,subsAutoLoadSidecar: null == subsAutoLoadSidecar ? _self.subsAutoLoadSidecar : subsAutoLoadSidecar // ignore: cast_nullable_to_non_nullable
as bool,audioPreferredLangs: null == audioPreferredLangs ? _self._audioPreferredLangs : audioPreferredLangs // ignore: cast_nullable_to_non_nullable
as List<String>,audioDevice: null == audioDevice ? _self.audioDevice : audioDevice // ignore: cast_nullable_to_non_nullable
as String,musicGapless: null == musicGapless ? _self.musicGapless : musicGapless // ignore: cast_nullable_to_non_nullable
as bool,musicReplayGain: null == musicReplayGain ? _self.musicReplayGain : musicReplayGain // ignore: cast_nullable_to_non_nullable
as String,eqEnabled: null == eqEnabled ? _self.eqEnabled : eqEnabled // ignore: cast_nullable_to_non_nullable
as bool,eqPreset: null == eqPreset ? _self.eqPreset : eqPreset // ignore: cast_nullable_to_non_nullable
as String,eqBands: null == eqBands ? _self._eqBands : eqBands // ignore: cast_nullable_to_non_nullable
as List<double>,eqPreamp: null == eqPreamp ? _self.eqPreamp : eqPreamp // ignore: cast_nullable_to_non_nullable
as double,themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as String,sidebarWidth: null == sidebarWidth ? _self.sidebarWidth : sidebarWidth // ignore: cast_nullable_to_non_nullable
as double,sidebarCollapsed: null == sidebarCollapsed ? _self.sidebarCollapsed : sidebarCollapsed // ignore: cast_nullable_to_non_nullable
as bool,rightPanelWidth: null == rightPanelWidth ? _self.rightPanelWidth : rightPanelWidth // ignore: cast_nullable_to_non_nullable
as double,miniPlayerBounds: freezed == miniPlayerBounds ? _self.miniPlayerBounds : miniPlayerBounds // ignore: cast_nullable_to_non_nullable
as MiniPlayerBounds?,openSubtitlesUsername: freezed == openSubtitlesUsername ? _self.openSubtitlesUsername : openSubtitlesUsername // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SubtitleStyleSettingCopyWith<$Res> get subsStyle {
  
  return $SubtitleStyleSettingCopyWith<$Res>(_self.subsStyle, (value) {
    return _then(_self.copyWith(subsStyle: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MiniPlayerBoundsCopyWith<$Res>? get miniPlayerBounds {
    if (_self.miniPlayerBounds == null) {
    return null;
  }

  return $MiniPlayerBoundsCopyWith<$Res>(_self.miniPlayerBounds!, (value) {
    return _then(_self.copyWith(miniPlayerBounds: value));
  });
}
}

// dart format on
