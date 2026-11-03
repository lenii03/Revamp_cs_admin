// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'approve_opening_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ApproveOpeningState {

 List<OpeningAccount> get staged; OpeningAccount? get selected; bool get isSending;/// Set when a send finishes; [noticeId] announces each new result.
 String get notice; bool get noticeIsError; int get noticeId;
/// Create a copy of ApproveOpeningState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApproveOpeningStateCopyWith<ApproveOpeningState> get copyWith => _$ApproveOpeningStateCopyWithImpl<ApproveOpeningState>(this as ApproveOpeningState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApproveOpeningState&&const DeepCollectionEquality().equals(other.staged, staged)&&(identical(other.selected, selected) || other.selected == selected)&&(identical(other.isSending, isSending) || other.isSending == isSending)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.noticeIsError, noticeIsError) || other.noticeIsError == noticeIsError)&&(identical(other.noticeId, noticeId) || other.noticeId == noticeId));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(staged),selected,isSending,notice,noticeIsError,noticeId);

@override
String toString() {
  return 'ApproveOpeningState(staged: $staged, selected: $selected, isSending: $isSending, notice: $notice, noticeIsError: $noticeIsError, noticeId: $noticeId)';
}


}

/// @nodoc
abstract mixin class $ApproveOpeningStateCopyWith<$Res>  {
  factory $ApproveOpeningStateCopyWith(ApproveOpeningState value, $Res Function(ApproveOpeningState) _then) = _$ApproveOpeningStateCopyWithImpl;
@useResult
$Res call({
 List<OpeningAccount> staged, OpeningAccount? selected, bool isSending, String notice, bool noticeIsError, int noticeId
});




}
/// @nodoc
class _$ApproveOpeningStateCopyWithImpl<$Res>
    implements $ApproveOpeningStateCopyWith<$Res> {
  _$ApproveOpeningStateCopyWithImpl(this._self, this._then);

  final ApproveOpeningState _self;
  final $Res Function(ApproveOpeningState) _then;

/// Create a copy of ApproveOpeningState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? staged = null,Object? selected = freezed,Object? isSending = null,Object? notice = null,Object? noticeIsError = null,Object? noticeId = null,}) {
  return _then(ApproveOpeningState(
staged: null == staged ? _self.staged : staged // ignore: cast_nullable_to_non_nullable
as List<OpeningAccount>,selected: freezed == selected ? _self.selected : selected // ignore: cast_nullable_to_non_nullable
as OpeningAccount?,isSending: null == isSending ? _self.isSending : isSending // ignore: cast_nullable_to_non_nullable
as bool,notice: null == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as String,noticeIsError: null == noticeIsError ? _self.noticeIsError : noticeIsError // ignore: cast_nullable_to_non_nullable
as bool,noticeId: null == noticeId ? _self.noticeId : noticeId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ApproveOpeningState].
extension ApproveOpeningStatePatterns on ApproveOpeningState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ApproveOpeningState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ApproveOpeningState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ApproveOpeningState value)  $default,){
final _that = this;
switch (_that) {
case _ApproveOpeningState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ApproveOpeningState value)?  $default,){
final _that = this;
switch (_that) {
case _ApproveOpeningState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<OpeningAccount> staged,  OpeningAccount? selected,  bool isSending,  String notice,  bool noticeIsError,  int noticeId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ApproveOpeningState() when $default != null:
return $default(_that.staged,_that.selected,_that.isSending,_that.notice,_that.noticeIsError,_that.noticeId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<OpeningAccount> staged,  OpeningAccount? selected,  bool isSending,  String notice,  bool noticeIsError,  int noticeId)  $default,) {final _that = this;
switch (_that) {
case _ApproveOpeningState():
return $default(_that.staged,_that.selected,_that.isSending,_that.notice,_that.noticeIsError,_that.noticeId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<OpeningAccount> staged,  OpeningAccount? selected,  bool isSending,  String notice,  bool noticeIsError,  int noticeId)?  $default,) {final _that = this;
switch (_that) {
case _ApproveOpeningState() when $default != null:
return $default(_that.staged,_that.selected,_that.isSending,_that.notice,_that.noticeIsError,_that.noticeId);case _:
  return null;

}
}

}

/// @nodoc


class _ApproveOpeningState extends ApproveOpeningState {
  const _ApproveOpeningState({ List<OpeningAccount> staged = const <OpeningAccount>[], this.selected, this.isSending = false, this.notice = '', this.noticeIsError = false, this.noticeId = 0}): _staged = staged,super._();
  

 final  List<OpeningAccount> _staged;
@override@JsonKey() List<OpeningAccount> get staged {
  if (_staged is EqualUnmodifiableListView) return _staged;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_staged);
}

@override final  OpeningAccount? selected;
@override@JsonKey() final  bool isSending;
/// Set when a send finishes; [noticeId] announces each new result.
@override@JsonKey() final  String notice;
@override@JsonKey() final  bool noticeIsError;
@override@JsonKey() final  int noticeId;

/// Create a copy of ApproveOpeningState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ApproveOpeningStateCopyWith<_ApproveOpeningState> get copyWith => __$ApproveOpeningStateCopyWithImpl<_ApproveOpeningState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ApproveOpeningState&&const DeepCollectionEquality().equals(other._staged, _staged)&&(identical(other.selected, selected) || other.selected == selected)&&(identical(other.isSending, isSending) || other.isSending == isSending)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.noticeIsError, noticeIsError) || other.noticeIsError == noticeIsError)&&(identical(other.noticeId, noticeId) || other.noticeId == noticeId));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_staged),selected,isSending,notice,noticeIsError,noticeId);

@override
String toString() {
  return 'ApproveOpeningState(staged: $staged, selected: $selected, isSending: $isSending, notice: $notice, noticeIsError: $noticeIsError, noticeId: $noticeId)';
}


}

/// @nodoc
abstract mixin class _$ApproveOpeningStateCopyWith<$Res> implements $ApproveOpeningStateCopyWith<$Res> {
  factory _$ApproveOpeningStateCopyWith(_ApproveOpeningState value, $Res Function(_ApproveOpeningState) _then) = __$ApproveOpeningStateCopyWithImpl;
@override @useResult
$Res call({
 List<OpeningAccount> staged, OpeningAccount? selected, bool isSending, String notice, bool noticeIsError, int noticeId
});




}
/// @nodoc
class __$ApproveOpeningStateCopyWithImpl<$Res>
    implements _$ApproveOpeningStateCopyWith<$Res> {
  __$ApproveOpeningStateCopyWithImpl(this._self, this._then);

  final _ApproveOpeningState _self;
  final $Res Function(_ApproveOpeningState) _then;

/// Create a copy of ApproveOpeningState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? staged = null,Object? selected = freezed,Object? isSending = null,Object? notice = null,Object? noticeIsError = null,Object? noticeId = null,}) {
  return _then(_ApproveOpeningState(
staged: null == staged ? _self._staged : staged // ignore: cast_nullable_to_non_nullable
as List<OpeningAccount>,selected: freezed == selected ? _self.selected : selected // ignore: cast_nullable_to_non_nullable
as OpeningAccount?,isSending: null == isSending ? _self.isSending : isSending // ignore: cast_nullable_to_non_nullable
as bool,notice: null == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as String,noticeIsError: null == noticeIsError ? _self.noticeIsError : noticeIsError // ignore: cast_nullable_to_non_nullable
as bool,noticeId: null == noticeId ? _self.noticeId : noticeId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
