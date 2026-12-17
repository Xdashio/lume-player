// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'player_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PlayerState {

/// Path or URI of the current playlist entry, null when nothing is open.
 String? get media;/// Which playlist entry plays now (-1 when none). The same song can be
/// in a queue twice, so the path alone doesn't say which.
 int get playlistIndex;/// How many entries the playlist holds: more than one when files were
/// opened together (N moves through them, not the folder).
 int get playlistLength;/// Whether the player holds a video or music (docs/02 — One player,
/// two modes).
 PlaybackMode get mode; Duration get position; Duration get duration;/// Buffered fraction 0.0–1.0.
 double get buffered; bool get playing;/// Volume 0–100 as the user set it. Boost is kept apart in
/// [volumeBoost]; mpv gets both combined.
 double get volume;/// Volume boost 100–600% (Playback page). 100 = no boost.
 double get volumeBoost;/// How the picture fits the window (Playback page).
 ZoomMode get zoom;/// Modify colors values (docs/04).
 VideoColors get colors;/// Kept locally: mpv's `mute` has no engine event yet.
 bool get muted;/// Playback rate (mpv `speed`).
 double get speed; Tracks get tracks; String? get selectedAudioId; String? get selectedSubtitleId;/// Subtitle delay in seconds.
 double get subDelay;/// Audio page delay in ms (docs/04 — Audio delay); positive plays
/// sound later.
 int get audioDelayMs;/// Where the sound plays now, once known (P2-05b).
 AudioOutput? get audioOutput;/// Delay saved for audioOutput in ms; adds to audioDelayMs.
 int get outputDelayMs;/// Whether subtitles show (C key). Lume draws them, so this is UI state.
 bool get subtitlesVisible; int get width; int get height; Object? get error;
/// Create a copy of PlayerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlayerStateCopyWith<PlayerState> get copyWith => _$PlayerStateCopyWithImpl<PlayerState>(this as PlayerState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PlayerState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlayerState&&(identical(other.media, _this.media) || other.media == _this.media)&&(identical(other.playlistIndex, _this.playlistIndex) || other.playlistIndex == _this.playlistIndex)&&(identical(other.playlistLength, _this.playlistLength) || other.playlistLength == _this.playlistLength)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.duration, _this.duration) || other.duration == _this.duration)&&(identical(other.buffered, _this.buffered) || other.buffered == _this.buffered)&&(identical(other.playing, _this.playing) || other.playing == _this.playing)&&(identical(other.volume, _this.volume) || other.volume == _this.volume)&&(identical(other.volumeBoost, _this.volumeBoost) || other.volumeBoost == _this.volumeBoost)&&(identical(other.zoom, _this.zoom) || other.zoom == _this.zoom)&&(identical(other.colors, _this.colors) || other.colors == _this.colors)&&(identical(other.muted, _this.muted) || other.muted == _this.muted)&&(identical(other.speed, _this.speed) || other.speed == _this.speed)&&(identical(other.tracks, _this.tracks) || other.tracks == _this.tracks)&&(identical(other.selectedAudioId, _this.selectedAudioId) || other.selectedAudioId == _this.selectedAudioId)&&(identical(other.selectedSubtitleId, _this.selectedSubtitleId) || other.selectedSubtitleId == _this.selectedSubtitleId)&&(identical(other.subDelay, _this.subDelay) || other.subDelay == _this.subDelay)&&(identical(other.audioDelayMs, _this.audioDelayMs) || other.audioDelayMs == _this.audioDelayMs)&&(identical(other.audioOutput, _this.audioOutput) || other.audioOutput == _this.audioOutput)&&(identical(other.outputDelayMs, _this.outputDelayMs) || other.outputDelayMs == _this.outputDelayMs)&&(identical(other.subtitlesVisible, _this.subtitlesVisible) || other.subtitlesVisible == _this.subtitlesVisible)&&(identical(other.width, _this.width) || other.width == _this.width)&&(identical(other.height, _this.height) || other.height == _this.height)&&const DeepCollectionEquality().equals(other.error, _this.error));
}


@override
int get hashCode {
  final _this = this as PlayerState;
  return Object.hashAll([runtimeType,_this.media,_this.playlistIndex,_this.playlistLength,_this.mode,_this.position,_this.duration,_this.buffered,_this.playing,_this.volume,_this.volumeBoost,_this.zoom,_this.colors,_this.muted,_this.speed,_this.tracks,_this.selectedAudioId,_this.selectedSubtitleId,_this.subDelay,_this.audioDelayMs,_this.audioOutput,_this.outputDelayMs,_this.subtitlesVisible,_this.width,_this.height,const DeepCollectionEquality().hash(_this.error)]);
}

@override
String toString() {
  final _this = this as PlayerState;
  return 'PlayerState(media: ${_this.media}, playlistIndex: ${_this.playlistIndex}, playlistLength: ${_this.playlistLength}, mode: ${_this.mode}, position: ${_this.position}, duration: ${_this.duration}, buffered: ${_this.buffered}, playing: ${_this.playing}, volume: ${_this.volume}, volumeBoost: ${_this.volumeBoost}, zoom: ${_this.zoom}, colors: ${_this.colors}, muted: ${_this.muted}, speed: ${_this.speed}, tracks: ${_this.tracks}, selectedAudioId: ${_this.selectedAudioId}, selectedSubtitleId: ${_this.selectedSubtitleId}, subDelay: ${_this.subDelay}, audioDelayMs: ${_this.audioDelayMs}, audioOutput: ${_this.audioOutput}, outputDelayMs: ${_this.outputDelayMs}, subtitlesVisible: ${_this.subtitlesVisible}, width: ${_this.width}, height: ${_this.height}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $PlayerStateCopyWith<$Res>  {
  factory $PlayerStateCopyWith(PlayerState value, $Res Function(PlayerState) _then) = _$PlayerStateCopyWithImpl;
@useResult
$Res call({
 String? media, int playlistIndex, int playlistLength, PlaybackMode mode, Duration position, Duration duration, double buffered, bool playing, double volume, double volumeBoost, ZoomMode zoom, VideoColors colors, bool muted, double speed, Tracks tracks, String? selectedAudioId, String? selectedSubtitleId, double subDelay, int audioDelayMs, AudioOutput? audioOutput, int outputDelayMs, bool subtitlesVisible, int width, int height, Object? error
});




}
/// @nodoc
class _$PlayerStateCopyWithImpl<$Res>
    implements $PlayerStateCopyWith<$Res> {
  _$PlayerStateCopyWithImpl(this._self, this._then);

  final PlayerState _self;
  final $Res Function(PlayerState) _then;

/// Create a copy of PlayerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? media = freezed,Object? playlistIndex = null,Object? playlistLength = null,Object? mode = null,Object? position = null,Object? duration = null,Object? buffered = null,Object? playing = null,Object? volume = null,Object? volumeBoost = null,Object? zoom = null,Object? colors = null,Object? muted = null,Object? speed = null,Object? tracks = null,Object? selectedAudioId = freezed,Object? selectedSubtitleId = freezed,Object? subDelay = null,Object? audioDelayMs = null,Object? audioOutput = freezed,Object? outputDelayMs = null,Object? subtitlesVisible = null,Object? width = null,Object? height = null,Object? error = freezed,}) {
  return _then(PlayerState(
media: freezed == media ? _self.media : media // ignore: cast_nullable_to_non_nullable
as String?,playlistIndex: null == playlistIndex ? _self.playlistIndex : playlistIndex // ignore: cast_nullable_to_non_nullable
as int,playlistLength: null == playlistLength ? _self.playlistLength : playlistLength // ignore: cast_nullable_to_non_nullable
as int,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as PlaybackMode,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Duration,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,buffered: null == buffered ? _self.buffered : buffered // ignore: cast_nullable_to_non_nullable
as double,playing: null == playing ? _self.playing : playing // ignore: cast_nullable_to_non_nullable
as bool,volume: null == volume ? _self.volume : volume // ignore: cast_nullable_to_non_nullable
as double,volumeBoost: null == volumeBoost ? _self.volumeBoost : volumeBoost // ignore: cast_nullable_to_non_nullable
as double,zoom: null == zoom ? _self.zoom : zoom // ignore: cast_nullable_to_non_nullable
as ZoomMode,colors: null == colors ? _self.colors : colors // ignore: cast_nullable_to_non_nullable
as VideoColors,muted: null == muted ? _self.muted : muted // ignore: cast_nullable_to_non_nullable
as bool,speed: null == speed ? _self.speed : speed // ignore: cast_nullable_to_non_nullable
as double,tracks: null == tracks ? _self.tracks : tracks // ignore: cast_nullable_to_non_nullable
as Tracks,selectedAudioId: freezed == selectedAudioId ? _self.selectedAudioId : selectedAudioId // ignore: cast_nullable_to_non_nullable
as String?,selectedSubtitleId: freezed == selectedSubtitleId ? _self.selectedSubtitleId : selectedSubtitleId // ignore: cast_nullable_to_non_nullable
as String?,subDelay: null == subDelay ? _self.subDelay : subDelay // ignore: cast_nullable_to_non_nullable
as double,audioDelayMs: null == audioDelayMs ? _self.audioDelayMs : audioDelayMs // ignore: cast_nullable_to_non_nullable
as int,audioOutput: freezed == audioOutput ? _self.audioOutput : audioOutput // ignore: cast_nullable_to_non_nullable
as AudioOutput?,outputDelayMs: null == outputDelayMs ? _self.outputDelayMs : outputDelayMs // ignore: cast_nullable_to_non_nullable
as int,subtitlesVisible: null == subtitlesVisible ? _self.subtitlesVisible : subtitlesVisible // ignore: cast_nullable_to_non_nullable
as bool,width: null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as int,height: null == height ? _self.height : height // ignore: cast_nullable_to_non_nullable
as int,error: freezed == error ? _self.error : error ,
  ));
}

}


/// Adds pattern-matching-related methods to [PlayerState].
extension PlayerStatePatterns on PlayerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlayerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlayerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlayerState value)  $default,){
final _that = this;
switch (_that) {
case _PlayerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlayerState value)?  $default,){
final _that = this;
switch (_that) {
case _PlayerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? media,  int playlistIndex,  int playlistLength,  PlaybackMode mode,  Duration position,  Duration duration,  double buffered,  bool playing,  double volume,  double volumeBoost,  ZoomMode zoom,  VideoColors colors,  bool muted,  double speed,  Tracks tracks,  String? selectedAudioId,  String? selectedSubtitleId,  double subDelay,  int audioDelayMs,  AudioOutput? audioOutput,  int outputDelayMs,  bool subtitlesVisible,  int width,  int height,  Object? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlayerState() when $default != null:
return $default(_that.media,_that.playlistIndex,_that.playlistLength,_that.mode,_that.position,_that.duration,_that.buffered,_that.playing,_that.volume,_that.volumeBoost,_that.zoom,_that.colors,_that.muted,_that.speed,_that.tracks,_that.selectedAudioId,_that.selectedSubtitleId,_that.subDelay,_that.audioDelayMs,_that.audioOutput,_that.outputDelayMs,_that.subtitlesVisible,_that.width,_that.height,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? media,  int playlistIndex,  int playlistLength,  PlaybackMode mode,  Duration position,  Duration duration,  double buffered,  bool playing,  double volume,  double volumeBoost,  ZoomMode zoom,  VideoColors colors,  bool muted,  double speed,  Tracks tracks,  String? selectedAudioId,  String? selectedSubtitleId,  double subDelay,  int audioDelayMs,  AudioOutput? audioOutput,  int outputDelayMs,  bool subtitlesVisible,  int width,  int height,  Object? error)  $default,) {final _that = this;
switch (_that) {
case _PlayerState():
return $default(_that.media,_that.playlistIndex,_that.playlistLength,_that.mode,_that.position,_that.duration,_that.buffered,_that.playing,_that.volume,_that.volumeBoost,_that.zoom,_that.colors,_that.muted,_that.speed,_that.tracks,_that.selectedAudioId,_that.selectedSubtitleId,_that.subDelay,_that.audioDelayMs,_that.audioOutput,_that.outputDelayMs,_that.subtitlesVisible,_that.width,_that.height,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? media,  int playlistIndex,  int playlistLength,  PlaybackMode mode,  Duration position,  Duration duration,  double buffered,  bool playing,  double volume,  double volumeBoost,  ZoomMode zoom,  VideoColors colors,  bool muted,  double speed,  Tracks tracks,  String? selectedAudioId,  String? selectedSubtitleId,  double subDelay,  int audioDelayMs,  AudioOutput? audioOutput,  int outputDelayMs,  bool subtitlesVisible,  int width,  int height,  Object? error)?  $default,) {final _that = this;
switch (_that) {
case _PlayerState() when $default != null:
return $default(_that.media,_that.playlistIndex,_that.playlistLength,_that.mode,_that.position,_that.duration,_that.buffered,_that.playing,_that.volume,_that.volumeBoost,_that.zoom,_that.colors,_that.muted,_that.speed,_that.tracks,_that.selectedAudioId,_that.selectedSubtitleId,_that.subDelay,_that.audioDelayMs,_that.audioOutput,_that.outputDelayMs,_that.subtitlesVisible,_that.width,_that.height,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _PlayerState extends PlayerState {
  const _PlayerState({this.media, this.playlistIndex = -1, this.playlistLength = 0, this.mode = PlaybackMode.video, this.position = Duration.zero, this.duration = Duration.zero, this.buffered = 0.0, this.playing = false, this.volume = 100.0, this.volumeBoost = 100.0, this.zoom = ZoomMode.original, this.colors = const VideoColors(), this.muted = false, this.speed = 1.0, this.tracks = const Tracks(), this.selectedAudioId, this.selectedSubtitleId, this.subDelay = 0.0, this.audioDelayMs = 0, this.audioOutput, this.outputDelayMs = 0, this.subtitlesVisible = true, this.width = 0, this.height = 0, this.error}): super._();
  

/// Path or URI of the current playlist entry, null when nothing is open.
@override final  String? media;
/// Which playlist entry plays now (-1 when none). The same song can be
/// in a queue twice, so the path alone doesn't say which.
@override@JsonKey() final  int playlistIndex;
/// How many entries the playlist holds: more than one when files were
/// opened together (N moves through them, not the folder).
@override@JsonKey() final  int playlistLength;
/// Whether the player holds a video or music (docs/02 — One player,
/// two modes).
@override@JsonKey() final  PlaybackMode mode;
@override@JsonKey() final  Duration position;
@override@JsonKey() final  Duration duration;
/// Buffered fraction 0.0–1.0.
@override@JsonKey() final  double buffered;
@override@JsonKey() final  bool playing;
/// Volume 0–100 as the user set it. Boost is kept apart in
/// [volumeBoost]; mpv gets both combined.
@override@JsonKey() final  double volume;
/// Volume boost 100–600% (Playback page). 100 = no boost.
@override@JsonKey() final  double volumeBoost;
/// How the picture fits the window (Playback page).
@override@JsonKey() final  ZoomMode zoom;
/// Modify colors values (docs/04).
@override@JsonKey() final  VideoColors colors;
/// Kept locally: mpv's `mute` has no engine event yet.
@override@JsonKey() final  bool muted;
/// Playback rate (mpv `speed`).
@override@JsonKey() final  double speed;
@override@JsonKey() final  Tracks tracks;
@override final  String? selectedAudioId;
@override final  String? selectedSubtitleId;
/// Subtitle delay in seconds.
@override@JsonKey() final  double subDelay;
/// Audio page delay in ms (docs/04 — Audio delay); positive plays
/// sound later.
@override@JsonKey() final  int audioDelayMs;
/// Where the sound plays now, once known (P2-05b).
@override final  AudioOutput? audioOutput;
/// Delay saved for audioOutput in ms; adds to audioDelayMs.
@override@JsonKey() final  int outputDelayMs;
/// Whether subtitles show (C key). Lume draws them, so this is UI state.
@override@JsonKey() final  bool subtitlesVisible;
@override@JsonKey() final  int width;
@override@JsonKey() final  int height;
@override final  Object? error;

/// Create a copy of PlayerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlayerStateCopyWith<_PlayerState> get copyWith => __$PlayerStateCopyWithImpl<_PlayerState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlayerState&&(identical(other.media, media) || other.media == media)&&(identical(other.playlistIndex, playlistIndex) || other.playlistIndex == playlistIndex)&&(identical(other.playlistLength, playlistLength) || other.playlistLength == playlistLength)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.position, position) || other.position == position)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.buffered, buffered) || other.buffered == buffered)&&(identical(other.playing, playing) || other.playing == playing)&&(identical(other.volume, volume) || other.volume == volume)&&(identical(other.volumeBoost, volumeBoost) || other.volumeBoost == volumeBoost)&&(identical(other.zoom, zoom) || other.zoom == zoom)&&(identical(other.colors, colors) || other.colors == colors)&&(identical(other.muted, muted) || other.muted == muted)&&(identical(other.speed, speed) || other.speed == speed)&&(identical(other.tracks, tracks) || other.tracks == tracks)&&(identical(other.selectedAudioId, selectedAudioId) || other.selectedAudioId == selectedAudioId)&&(identical(other.selectedSubtitleId, selectedSubtitleId) || other.selectedSubtitleId == selectedSubtitleId)&&(identical(other.subDelay, subDelay) || other.subDelay == subDelay)&&(identical(other.audioDelayMs, audioDelayMs) || other.audioDelayMs == audioDelayMs)&&(identical(other.audioOutput, audioOutput) || other.audioOutput == audioOutput)&&(identical(other.outputDelayMs, outputDelayMs) || other.outputDelayMs == outputDelayMs)&&(identical(other.subtitlesVisible, subtitlesVisible) || other.subtitlesVisible == subtitlesVisible)&&(identical(other.width, width) || other.width == width)&&(identical(other.height, height) || other.height == height)&&const DeepCollectionEquality().equals(other.error, error));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,media,playlistIndex,playlistLength,mode,position,duration,buffered,playing,volume,volumeBoost,zoom,colors,muted,speed,tracks,selectedAudioId,selectedSubtitleId,subDelay,audioDelayMs,audioOutput,outputDelayMs,subtitlesVisible,width,height,const DeepCollectionEquality().hash(error)]);
}

@override
String toString() {
    return 'PlayerState(media: $media, playlistIndex: $playlistIndex, playlistLength: $playlistLength, mode: $mode, position: $position, duration: $duration, buffered: $buffered, playing: $playing, volume: $volume, volumeBoost: $volumeBoost, zoom: $zoom, colors: $colors, muted: $muted, speed: $speed, tracks: $tracks, selectedAudioId: $selectedAudioId, selectedSubtitleId: $selectedSubtitleId, subDelay: $subDelay, audioDelayMs: $audioDelayMs, audioOutput: $audioOutput, outputDelayMs: $outputDelayMs, subtitlesVisible: $subtitlesVisible, width: $width, height: $height, error: $error)';
}


}

/// @nodoc
abstract mixin class _$PlayerStateCopyWith<$Res> implements $PlayerStateCopyWith<$Res> {
  factory _$PlayerStateCopyWith(_PlayerState value, $Res Function(_PlayerState) _then) = __$PlayerStateCopyWithImpl;
@override @useResult
$Res call({
 String? media, int playlistIndex, int playlistLength, PlaybackMode mode, Duration position, Duration duration, double buffered, bool playing, double volume, double volumeBoost, ZoomMode zoom, VideoColors colors, bool muted, double speed, Tracks tracks, String? selectedAudioId, String? selectedSubtitleId, double subDelay, int audioDelayMs, AudioOutput? audioOutput, int outputDelayMs, bool subtitlesVisible, int width, int height, Object? error
});




}
/// @nodoc
class __$PlayerStateCopyWithImpl<$Res>
    implements _$PlayerStateCopyWith<$Res> {
  __$PlayerStateCopyWithImpl(this._self, this._then);

  final _PlayerState _self;
  final $Res Function(_PlayerState) _then;

/// Create a copy of PlayerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? media = freezed,Object? playlistIndex = null,Object? playlistLength = null,Object? mode = null,Object? position = null,Object? duration = null,Object? buffered = null,Object? playing = null,Object? volume = null,Object? volumeBoost = null,Object? zoom = null,Object? colors = null,Object? muted = null,Object? speed = null,Object? tracks = null,Object? selectedAudioId = freezed,Object? selectedSubtitleId = freezed,Object? subDelay = null,Object? audioDelayMs = null,Object? audioOutput = freezed,Object? outputDelayMs = null,Object? subtitlesVisible = null,Object? width = null,Object? height = null,Object? error = freezed,}) {
  return _then(_PlayerState(
media: freezed == media ? _self.media : media // ignore: cast_nullable_to_non_nullable
as String?,playlistIndex: null == playlistIndex ? _self.playlistIndex : playlistIndex // ignore: cast_nullable_to_non_nullable
as int,playlistLength: null == playlistLength ? _self.playlistLength : playlistLength // ignore: cast_nullable_to_non_nullable
as int,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as PlaybackMode,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Duration,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,buffered: null == buffered ? _self.buffered : buffered // ignore: cast_nullable_to_non_nullable
as double,playing: null == playing ? _self.playing : playing // ignore: cast_nullable_to_non_nullable
as bool,volume: null == volume ? _self.volume : volume // ignore: cast_nullable_to_non_nullable
as double,volumeBoost: null == volumeBoost ? _self.volumeBoost : volumeBoost // ignore: cast_nullable_to_non_nullable
as double,zoom: null == zoom ? _self.zoom : zoom // ignore: cast_nullable_to_non_nullable
as ZoomMode,colors: null == colors ? _self.colors : colors // ignore: cast_nullable_to_non_nullable
as VideoColors,muted: null == muted ? _self.muted : muted // ignore: cast_nullable_to_non_nullable
as bool,speed: null == speed ? _self.speed : speed // ignore: cast_nullable_to_non_nullable
as double,tracks: null == tracks ? _self.tracks : tracks // ignore: cast_nullable_to_non_nullable
as Tracks,selectedAudioId: freezed == selectedAudioId ? _self.selectedAudioId : selectedAudioId // ignore: cast_nullable_to_non_nullable
as String?,selectedSubtitleId: freezed == selectedSubtitleId ? _self.selectedSubtitleId : selectedSubtitleId // ignore: cast_nullable_to_non_nullable
as String?,subDelay: null == subDelay ? _self.subDelay : subDelay // ignore: cast_nullable_to_non_nullable
as double,audioDelayMs: null == audioDelayMs ? _self.audioDelayMs : audioDelayMs // ignore: cast_nullable_to_non_nullable
as int,audioOutput: freezed == audioOutput ? _self.audioOutput : audioOutput // ignore: cast_nullable_to_non_nullable
as AudioOutput?,outputDelayMs: null == outputDelayMs ? _self.outputDelayMs : outputDelayMs // ignore: cast_nullable_to_non_nullable
as int,subtitlesVisible: null == subtitlesVisible ? _self.subtitlesVisible : subtitlesVisible // ignore: cast_nullable_to_non_nullable
as bool,width: null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as int,height: null == height ? _self.height : height // ignore: cast_nullable_to_non_nullable
as int,error: freezed == error ? _self.error : error ,
  ));
}


}

// dart format on
