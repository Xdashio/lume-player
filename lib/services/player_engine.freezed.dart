// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'player_engine.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EngineEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is EngineEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'EngineEvent()';
}


}

/// @nodoc
class $EngineEventCopyWith<$Res>  {
$EngineEventCopyWith(EngineEvent _, $Res Function(EngineEvent) __);
}


/// Adds pattern-matching-related methods to [EngineEvent].
extension EngineEventPatterns on EngineEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _Position value)?  position,TResult Function( _Duration value)?  duration,TResult Function( _Buffer value)?  buffer,TResult Function( _Playing value)?  playing,TResult Function( _Completed value)?  completed,TResult Function( _Tracks value)?  tracks,TResult Function( _Track value)?  track,TResult Function( _Volume value)?  volume,TResult Function( _Rate value)?  rate,TResult Function( _Size value)?  size,TResult Function( _Error value)?  error,TResult Function( _Playlist value)?  playlist,TResult Function( _SubDelay value)?  subDelay,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Position() when position != null:
return position(_that);case _Duration() when duration != null:
return duration(_that);case _Buffer() when buffer != null:
return buffer(_that);case _Playing() when playing != null:
return playing(_that);case _Completed() when completed != null:
return completed(_that);case _Tracks() when tracks != null:
return tracks(_that);case _Track() when track != null:
return track(_that);case _Volume() when volume != null:
return volume(_that);case _Rate() when rate != null:
return rate(_that);case _Size() when size != null:
return size(_that);case _Error() when error != null:
return error(_that);case _Playlist() when playlist != null:
return playlist(_that);case _SubDelay() when subDelay != null:
return subDelay(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _Position value)  position,required TResult Function( _Duration value)  duration,required TResult Function( _Buffer value)  buffer,required TResult Function( _Playing value)  playing,required TResult Function( _Completed value)  completed,required TResult Function( _Tracks value)  tracks,required TResult Function( _Track value)  track,required TResult Function( _Volume value)  volume,required TResult Function( _Rate value)  rate,required TResult Function( _Size value)  size,required TResult Function( _Error value)  error,required TResult Function( _Playlist value)  playlist,required TResult Function( _SubDelay value)  subDelay,}){
final _that = this;
switch (_that) {
case _Position():
return position(_that);case _Duration():
return duration(_that);case _Buffer():
return buffer(_that);case _Playing():
return playing(_that);case _Completed():
return completed(_that);case _Tracks():
return tracks(_that);case _Track():
return track(_that);case _Volume():
return volume(_that);case _Rate():
return rate(_that);case _Size():
return size(_that);case _Error():
return error(_that);case _Playlist():
return playlist(_that);case _SubDelay():
return subDelay(_that);case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _Position value)?  position,TResult? Function( _Duration value)?  duration,TResult? Function( _Buffer value)?  buffer,TResult? Function( _Playing value)?  playing,TResult? Function( _Completed value)?  completed,TResult? Function( _Tracks value)?  tracks,TResult? Function( _Track value)?  track,TResult? Function( _Volume value)?  volume,TResult? Function( _Rate value)?  rate,TResult? Function( _Size value)?  size,TResult? Function( _Error value)?  error,TResult? Function( _Playlist value)?  playlist,TResult? Function( _SubDelay value)?  subDelay,}){
final _that = this;
switch (_that) {
case _Position() when position != null:
return position(_that);case _Duration() when duration != null:
return duration(_that);case _Buffer() when buffer != null:
return buffer(_that);case _Playing() when playing != null:
return playing(_that);case _Completed() when completed != null:
return completed(_that);case _Tracks() when tracks != null:
return tracks(_that);case _Track() when track != null:
return track(_that);case _Volume() when volume != null:
return volume(_that);case _Rate() when rate != null:
return rate(_that);case _Size() when size != null:
return size(_that);case _Error() when error != null:
return error(_that);case _Playlist() when playlist != null:
return playlist(_that);case _SubDelay() when subDelay != null:
return subDelay(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( Duration position)?  position,TResult Function( Duration duration)?  duration,TResult Function( double buffer)?  buffer,TResult Function( bool playing)?  playing,TResult Function()?  completed,TResult Function( Tracks tracks)?  tracks,TResult Function( Track track)?  track,TResult Function( double volume)?  volume,TResult Function( double rate)?  rate,TResult Function( int width,  int height)?  size,TResult Function( Object error)?  error,TResult Function( Playlist playlist)?  playlist,TResult Function( double delay)?  subDelay,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Position() when position != null:
return position(_that.position);case _Duration() when duration != null:
return duration(_that.duration);case _Buffer() when buffer != null:
return buffer(_that.buffer);case _Playing() when playing != null:
return playing(_that.playing);case _Completed() when completed != null:
return completed();case _Tracks() when tracks != null:
return tracks(_that.tracks);case _Track() when track != null:
return track(_that.track);case _Volume() when volume != null:
return volume(_that.volume);case _Rate() when rate != null:
return rate(_that.rate);case _Size() when size != null:
return size(_that.width,_that.height);case _Error() when error != null:
return error(_that.error);case _Playlist() when playlist != null:
return playlist(_that.playlist);case _SubDelay() when subDelay != null:
return subDelay(_that.delay);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( Duration position)  position,required TResult Function( Duration duration)  duration,required TResult Function( double buffer)  buffer,required TResult Function( bool playing)  playing,required TResult Function()  completed,required TResult Function( Tracks tracks)  tracks,required TResult Function( Track track)  track,required TResult Function( double volume)  volume,required TResult Function( double rate)  rate,required TResult Function( int width,  int height)  size,required TResult Function( Object error)  error,required TResult Function( Playlist playlist)  playlist,required TResult Function( double delay)  subDelay,}) {final _that = this;
switch (_that) {
case _Position():
return position(_that.position);case _Duration():
return duration(_that.duration);case _Buffer():
return buffer(_that.buffer);case _Playing():
return playing(_that.playing);case _Completed():
return completed();case _Tracks():
return tracks(_that.tracks);case _Track():
return track(_that.track);case _Volume():
return volume(_that.volume);case _Rate():
return rate(_that.rate);case _Size():
return size(_that.width,_that.height);case _Error():
return error(_that.error);case _Playlist():
return playlist(_that.playlist);case _SubDelay():
return subDelay(_that.delay);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( Duration position)?  position,TResult? Function( Duration duration)?  duration,TResult? Function( double buffer)?  buffer,TResult? Function( bool playing)?  playing,TResult? Function()?  completed,TResult? Function( Tracks tracks)?  tracks,TResult? Function( Track track)?  track,TResult? Function( double volume)?  volume,TResult? Function( double rate)?  rate,TResult? Function( int width,  int height)?  size,TResult? Function( Object error)?  error,TResult? Function( Playlist playlist)?  playlist,TResult? Function( double delay)?  subDelay,}) {final _that = this;
switch (_that) {
case _Position() when position != null:
return position(_that.position);case _Duration() when duration != null:
return duration(_that.duration);case _Buffer() when buffer != null:
return buffer(_that.buffer);case _Playing() when playing != null:
return playing(_that.playing);case _Completed() when completed != null:
return completed();case _Tracks() when tracks != null:
return tracks(_that.tracks);case _Track() when track != null:
return track(_that.track);case _Volume() when volume != null:
return volume(_that.volume);case _Rate() when rate != null:
return rate(_that.rate);case _Size() when size != null:
return size(_that.width,_that.height);case _Error() when error != null:
return error(_that.error);case _Playlist() when playlist != null:
return playlist(_that.playlist);case _SubDelay() when subDelay != null:
return subDelay(_that.delay);case _:
  return null;

}
}

}

/// @nodoc


class _Position implements EngineEvent {
  const _Position(this.position);
  

 final  Duration position;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PositionCopyWith<_Position> get copyWith => __$PositionCopyWithImpl<_Position>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Position&&(identical(other.position, position) || other.position == position));
}


@override
int get hashCode {
    return Object.hash(runtimeType,position);
}

@override
String toString() {
    return 'EngineEvent.position(position: $position)';
}


}

/// @nodoc
abstract mixin class _$PositionCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$PositionCopyWith(_Position value, $Res Function(_Position) _then) = __$PositionCopyWithImpl;
@useResult
$Res call({
 Duration position
});




}
/// @nodoc
class __$PositionCopyWithImpl<$Res>
    implements _$PositionCopyWith<$Res> {
  __$PositionCopyWithImpl(this._self, this._then);

  final _Position _self;
  final $Res Function(_Position) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? position = null,}) {
  return _then(_Position(
null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Duration,
  ));
}


}

/// @nodoc


class _Duration implements EngineEvent {
  const _Duration(this.duration);
  

 final  Duration duration;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DurationCopyWith<_Duration> get copyWith => __$DurationCopyWithImpl<_Duration>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Duration&&(identical(other.duration, duration) || other.duration == duration));
}


@override
int get hashCode {
    return Object.hash(runtimeType,duration);
}

@override
String toString() {
    return 'EngineEvent.duration(duration: $duration)';
}


}

/// @nodoc
abstract mixin class _$DurationCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$DurationCopyWith(_Duration value, $Res Function(_Duration) _then) = __$DurationCopyWithImpl;
@useResult
$Res call({
 Duration duration
});




}
/// @nodoc
class __$DurationCopyWithImpl<$Res>
    implements _$DurationCopyWith<$Res> {
  __$DurationCopyWithImpl(this._self, this._then);

  final _Duration _self;
  final $Res Function(_Duration) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? duration = null,}) {
  return _then(_Duration(
null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,
  ));
}


}

/// @nodoc


class _Buffer implements EngineEvent {
  const _Buffer(this.buffer);
  

 final  double buffer;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BufferCopyWith<_Buffer> get copyWith => __$BufferCopyWithImpl<_Buffer>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Buffer&&(identical(other.buffer, buffer) || other.buffer == buffer));
}


@override
int get hashCode {
    return Object.hash(runtimeType,buffer);
}

@override
String toString() {
    return 'EngineEvent.buffer(buffer: $buffer)';
}


}

/// @nodoc
abstract mixin class _$BufferCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$BufferCopyWith(_Buffer value, $Res Function(_Buffer) _then) = __$BufferCopyWithImpl;
@useResult
$Res call({
 double buffer
});




}
/// @nodoc
class __$BufferCopyWithImpl<$Res>
    implements _$BufferCopyWith<$Res> {
  __$BufferCopyWithImpl(this._self, this._then);

  final _Buffer _self;
  final $Res Function(_Buffer) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? buffer = null,}) {
  return _then(_Buffer(
null == buffer ? _self.buffer : buffer // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc


class _Playing implements EngineEvent {
  const _Playing(this.playing);
  

 final  bool playing;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlayingCopyWith<_Playing> get copyWith => __$PlayingCopyWithImpl<_Playing>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Playing&&(identical(other.playing, playing) || other.playing == playing));
}


@override
int get hashCode {
    return Object.hash(runtimeType,playing);
}

@override
String toString() {
    return 'EngineEvent.playing(playing: $playing)';
}


}

/// @nodoc
abstract mixin class _$PlayingCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$PlayingCopyWith(_Playing value, $Res Function(_Playing) _then) = __$PlayingCopyWithImpl;
@useResult
$Res call({
 bool playing
});




}
/// @nodoc
class __$PlayingCopyWithImpl<$Res>
    implements _$PlayingCopyWith<$Res> {
  __$PlayingCopyWithImpl(this._self, this._then);

  final _Playing _self;
  final $Res Function(_Playing) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? playing = null,}) {
  return _then(_Playing(
null == playing ? _self.playing : playing // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class _Completed implements EngineEvent {
  const _Completed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Completed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'EngineEvent.completed()';
}


}




/// @nodoc


class _Tracks implements EngineEvent {
  const _Tracks(this.tracks);
  

 final  Tracks tracks;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TracksCopyWith<_Tracks> get copyWith => __$TracksCopyWithImpl<_Tracks>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Tracks&&(identical(other.tracks, tracks) || other.tracks == tracks));
}


@override
int get hashCode {
    return Object.hash(runtimeType,tracks);
}

@override
String toString() {
    return 'EngineEvent.tracks(tracks: $tracks)';
}


}

/// @nodoc
abstract mixin class _$TracksCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$TracksCopyWith(_Tracks value, $Res Function(_Tracks) _then) = __$TracksCopyWithImpl;
@useResult
$Res call({
 Tracks tracks
});




}
/// @nodoc
class __$TracksCopyWithImpl<$Res>
    implements _$TracksCopyWith<$Res> {
  __$TracksCopyWithImpl(this._self, this._then);

  final _Tracks _self;
  final $Res Function(_Tracks) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? tracks = null,}) {
  return _then(_Tracks(
null == tracks ? _self.tracks : tracks // ignore: cast_nullable_to_non_nullable
as Tracks,
  ));
}


}

/// @nodoc


class _Track implements EngineEvent {
  const _Track(this.track);
  

 final  Track track;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TrackCopyWith<_Track> get copyWith => __$TrackCopyWithImpl<_Track>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Track&&(identical(other.track, track) || other.track == track));
}


@override
int get hashCode {
    return Object.hash(runtimeType,track);
}

@override
String toString() {
    return 'EngineEvent.track(track: $track)';
}


}

/// @nodoc
abstract mixin class _$TrackCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$TrackCopyWith(_Track value, $Res Function(_Track) _then) = __$TrackCopyWithImpl;
@useResult
$Res call({
 Track track
});




}
/// @nodoc
class __$TrackCopyWithImpl<$Res>
    implements _$TrackCopyWith<$Res> {
  __$TrackCopyWithImpl(this._self, this._then);

  final _Track _self;
  final $Res Function(_Track) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? track = null,}) {
  return _then(_Track(
null == track ? _self.track : track // ignore: cast_nullable_to_non_nullable
as Track,
  ));
}


}

/// @nodoc


class _Volume implements EngineEvent {
  const _Volume(this.volume);
  

 final  double volume;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VolumeCopyWith<_Volume> get copyWith => __$VolumeCopyWithImpl<_Volume>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Volume&&(identical(other.volume, volume) || other.volume == volume));
}


@override
int get hashCode {
    return Object.hash(runtimeType,volume);
}

@override
String toString() {
    return 'EngineEvent.volume(volume: $volume)';
}


}

/// @nodoc
abstract mixin class _$VolumeCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$VolumeCopyWith(_Volume value, $Res Function(_Volume) _then) = __$VolumeCopyWithImpl;
@useResult
$Res call({
 double volume
});




}
/// @nodoc
class __$VolumeCopyWithImpl<$Res>
    implements _$VolumeCopyWith<$Res> {
  __$VolumeCopyWithImpl(this._self, this._then);

  final _Volume _self;
  final $Res Function(_Volume) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? volume = null,}) {
  return _then(_Volume(
null == volume ? _self.volume : volume // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc


class _Rate implements EngineEvent {
  const _Rate(this.rate);
  

 final  double rate;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RateCopyWith<_Rate> get copyWith => __$RateCopyWithImpl<_Rate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Rate&&(identical(other.rate, rate) || other.rate == rate));
}


@override
int get hashCode {
    return Object.hash(runtimeType,rate);
}

@override
String toString() {
    return 'EngineEvent.rate(rate: $rate)';
}


}

/// @nodoc
abstract mixin class _$RateCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$RateCopyWith(_Rate value, $Res Function(_Rate) _then) = __$RateCopyWithImpl;
@useResult
$Res call({
 double rate
});




}
/// @nodoc
class __$RateCopyWithImpl<$Res>
    implements _$RateCopyWith<$Res> {
  __$RateCopyWithImpl(this._self, this._then);

  final _Rate _self;
  final $Res Function(_Rate) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? rate = null,}) {
  return _then(_Rate(
null == rate ? _self.rate : rate // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc


class _Size implements EngineEvent {
  const _Size(this.width, this.height);
  

 final  int width;
 final  int height;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SizeCopyWith<_Size> get copyWith => __$SizeCopyWithImpl<_Size>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Size&&(identical(other.width, width) || other.width == width)&&(identical(other.height, height) || other.height == height));
}


@override
int get hashCode {
    return Object.hash(runtimeType,width,height);
}

@override
String toString() {
    return 'EngineEvent.size(width: $width, height: $height)';
}


}

/// @nodoc
abstract mixin class _$SizeCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$SizeCopyWith(_Size value, $Res Function(_Size) _then) = __$SizeCopyWithImpl;
@useResult
$Res call({
 int width, int height
});




}
/// @nodoc
class __$SizeCopyWithImpl<$Res>
    implements _$SizeCopyWith<$Res> {
  __$SizeCopyWithImpl(this._self, this._then);

  final _Size _self;
  final $Res Function(_Size) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? width = null,Object? height = null,}) {
  return _then(_Size(
null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as int,null == height ? _self.height : height // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class _Error implements EngineEvent {
  const _Error(this.error);
  

 final  Object error;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ErrorCopyWith<_Error> get copyWith => __$ErrorCopyWithImpl<_Error>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Error&&const DeepCollectionEquality().equals(other.error, error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(error));
}

@override
String toString() {
    return 'EngineEvent.error(error: $error)';
}


}

/// @nodoc
abstract mixin class _$ErrorCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$ErrorCopyWith(_Error value, $Res Function(_Error) _then) = __$ErrorCopyWithImpl;
@useResult
$Res call({
 Object error
});




}
/// @nodoc
class __$ErrorCopyWithImpl<$Res>
    implements _$ErrorCopyWith<$Res> {
  __$ErrorCopyWithImpl(this._self, this._then);

  final _Error _self;
  final $Res Function(_Error) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? error = null,}) {
  return _then(_Error(
null == error ? _self.error : error ,
  ));
}


}

/// @nodoc


class _Playlist implements EngineEvent {
  const _Playlist(this.playlist);
  

 final  Playlist playlist;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlaylistCopyWith<_Playlist> get copyWith => __$PlaylistCopyWithImpl<_Playlist>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Playlist&&(identical(other.playlist, playlist) || other.playlist == playlist));
}


@override
int get hashCode {
    return Object.hash(runtimeType,playlist);
}

@override
String toString() {
    return 'EngineEvent.playlist(playlist: $playlist)';
}


}

/// @nodoc
abstract mixin class _$PlaylistCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$PlaylistCopyWith(_Playlist value, $Res Function(_Playlist) _then) = __$PlaylistCopyWithImpl;
@useResult
$Res call({
 Playlist playlist
});




}
/// @nodoc
class __$PlaylistCopyWithImpl<$Res>
    implements _$PlaylistCopyWith<$Res> {
  __$PlaylistCopyWithImpl(this._self, this._then);

  final _Playlist _self;
  final $Res Function(_Playlist) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? playlist = null,}) {
  return _then(_Playlist(
null == playlist ? _self.playlist : playlist // ignore: cast_nullable_to_non_nullable
as Playlist,
  ));
}


}

/// @nodoc


class _SubDelay implements EngineEvent {
  const _SubDelay(this.delay);
  

 final  double delay;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubDelayCopyWith<_SubDelay> get copyWith => __$SubDelayCopyWithImpl<_SubDelay>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubDelay&&(identical(other.delay, delay) || other.delay == delay));
}


@override
int get hashCode {
    return Object.hash(runtimeType,delay);
}

@override
String toString() {
    return 'EngineEvent.subDelay(delay: $delay)';
}


}

/// @nodoc
abstract mixin class _$SubDelayCopyWith<$Res> implements $EngineEventCopyWith<$Res> {
  factory _$SubDelayCopyWith(_SubDelay value, $Res Function(_SubDelay) _then) = __$SubDelayCopyWithImpl;
@useResult
$Res call({
 double delay
});




}
/// @nodoc
class __$SubDelayCopyWithImpl<$Res>
    implements _$SubDelayCopyWith<$Res> {
  __$SubDelayCopyWithImpl(this._self, this._then);

  final _SubDelay _self;
  final $Res Function(_SubDelay) _then;

/// Create a copy of EngineEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? delay = null,}) {
  return _then(_SubDelay(
null == delay ? _self.delay : delay // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

// dart format on
