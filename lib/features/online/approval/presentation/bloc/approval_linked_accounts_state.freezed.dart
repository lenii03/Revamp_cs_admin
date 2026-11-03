// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'approval_linked_accounts_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ApprovalLinkedAccountsState {

 bool get isLinkedLoading; String get linkedError; List<ApprovalLinkedAccount> get linked; bool get isNewLinkedLoading; String get newLinkedError; List<ApprovalNewLinkedAccount> get newLinked;
/// Create a copy of ApprovalLinkedAccountsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApprovalLinkedAccountsStateCopyWith<ApprovalLinkedAccountsState> get copyWith => _$ApprovalLinkedAccountsStateCopyWithImpl<ApprovalLinkedAccountsState>(this as ApprovalLinkedAccountsState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApprovalLinkedAccountsState&&(identical(other.isLinkedLoading, isLinkedLoading) || other.isLinkedLoading == isLinkedLoading)&&(identical(other.linkedError, linkedError) || other.linkedError == linkedError)&&const DeepCollectionEquality().equals(other.linked, linked)&&(identical(other.isNewLinkedLoading, isNewLinkedLoading) || other.isNewLinkedLoading == isNewLinkedLoading)&&(identical(other.newLinkedError, newLinkedError) || other.newLinkedError == newLinkedError)&&const DeepCollectionEquality().equals(other.newLinked, newLinked));
}


@override
int get hashCode => Object.hash(runtimeType,isLinkedLoading,linkedError,const DeepCollectionEquality().hash(linked),isNewLinkedLoading,newLinkedError,const DeepCollectionEquality().hash(newLinked));

@override
String toString() {
  return 'ApprovalLinkedAccountsState(isLinkedLoading: $isLinkedLoading, linkedError: $linkedError, linked: $linked, isNewLinkedLoading: $isNewLinkedLoading, newLinkedError: $newLinkedError, newLinked: $newLinked)';
}


}

/// @nodoc
abstract mixin class $ApprovalLinkedAccountsStateCopyWith<$Res>  {
  factory $ApprovalLinkedAccountsStateCopyWith(ApprovalLinkedAccountsState value, $Res Function(ApprovalLinkedAccountsState) _then) = _$ApprovalLinkedAccountsStateCopyWithImpl;
@useResult
$Res call({
 bool isLinkedLoading, String linkedError, List<ApprovalLinkedAccount> linked, bool isNewLinkedLoading, String newLinkedError, List<ApprovalNewLinkedAccount> newLinked
});




}
/// @nodoc
class _$ApprovalLinkedAccountsStateCopyWithImpl<$Res>
    implements $ApprovalLinkedAccountsStateCopyWith<$Res> {
  _$ApprovalLinkedAccountsStateCopyWithImpl(this._self, this._then);

  final ApprovalLinkedAccountsState _self;
  final $Res Function(ApprovalLinkedAccountsState) _then;

/// Create a copy of ApprovalLinkedAccountsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLinkedLoading = null,Object? linkedError = null,Object? linked = null,Object? isNewLinkedLoading = null,Object? newLinkedError = null,Object? newLinked = null,}) {
  return _then(ApprovalLinkedAccountsState(
isLinkedLoading: null == isLinkedLoading ? _self.isLinkedLoading : isLinkedLoading // ignore: cast_nullable_to_non_nullable
as bool,linkedError: null == linkedError ? _self.linkedError : linkedError // ignore: cast_nullable_to_non_nullable
as String,linked: null == linked ? _self.linked : linked // ignore: cast_nullable_to_non_nullable
as List<ApprovalLinkedAccount>,isNewLinkedLoading: null == isNewLinkedLoading ? _self.isNewLinkedLoading : isNewLinkedLoading // ignore: cast_nullable_to_non_nullable
as bool,newLinkedError: null == newLinkedError ? _self.newLinkedError : newLinkedError // ignore: cast_nullable_to_non_nullable
as String,newLinked: null == newLinked ? _self.newLinked : newLinked // ignore: cast_nullable_to_non_nullable
as List<ApprovalNewLinkedAccount>,
  ));
}

}


/// Adds pattern-matching-related methods to [ApprovalLinkedAccountsState].
extension ApprovalLinkedAccountsStatePatterns on ApprovalLinkedAccountsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ApprovalLinkedAccountsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ApprovalLinkedAccountsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ApprovalLinkedAccountsState value)  $default,){
final _that = this;
switch (_that) {
case _ApprovalLinkedAccountsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ApprovalLinkedAccountsState value)?  $default,){
final _that = this;
switch (_that) {
case _ApprovalLinkedAccountsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLinkedLoading,  String linkedError,  List<ApprovalLinkedAccount> linked,  bool isNewLinkedLoading,  String newLinkedError,  List<ApprovalNewLinkedAccount> newLinked)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ApprovalLinkedAccountsState() when $default != null:
return $default(_that.isLinkedLoading,_that.linkedError,_that.linked,_that.isNewLinkedLoading,_that.newLinkedError,_that.newLinked);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLinkedLoading,  String linkedError,  List<ApprovalLinkedAccount> linked,  bool isNewLinkedLoading,  String newLinkedError,  List<ApprovalNewLinkedAccount> newLinked)  $default,) {final _that = this;
switch (_that) {
case _ApprovalLinkedAccountsState():
return $default(_that.isLinkedLoading,_that.linkedError,_that.linked,_that.isNewLinkedLoading,_that.newLinkedError,_that.newLinked);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLinkedLoading,  String linkedError,  List<ApprovalLinkedAccount> linked,  bool isNewLinkedLoading,  String newLinkedError,  List<ApprovalNewLinkedAccount> newLinked)?  $default,) {final _that = this;
switch (_that) {
case _ApprovalLinkedAccountsState() when $default != null:
return $default(_that.isLinkedLoading,_that.linkedError,_that.linked,_that.isNewLinkedLoading,_that.newLinkedError,_that.newLinked);case _:
  return null;

}
}

}

/// @nodoc


class _ApprovalLinkedAccountsState implements ApprovalLinkedAccountsState {
  const _ApprovalLinkedAccountsState({this.isLinkedLoading = true, this.linkedError = '',  List<ApprovalLinkedAccount> linked = const <ApprovalLinkedAccount>[], this.isNewLinkedLoading = true, this.newLinkedError = '',  List<ApprovalNewLinkedAccount> newLinked = const <ApprovalNewLinkedAccount>[]}): _linked = linked,_newLinked = newLinked;
  

@override@JsonKey() final  bool isLinkedLoading;
@override@JsonKey() final  String linkedError;
 final  List<ApprovalLinkedAccount> _linked;
@override@JsonKey() List<ApprovalLinkedAccount> get linked {
  if (_linked is EqualUnmodifiableListView) return _linked;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_linked);
}

@override@JsonKey() final  bool isNewLinkedLoading;
@override@JsonKey() final  String newLinkedError;
 final  List<ApprovalNewLinkedAccount> _newLinked;
@override@JsonKey() List<ApprovalNewLinkedAccount> get newLinked {
  if (_newLinked is EqualUnmodifiableListView) return _newLinked;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_newLinked);
}


/// Create a copy of ApprovalLinkedAccountsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ApprovalLinkedAccountsStateCopyWith<_ApprovalLinkedAccountsState> get copyWith => __$ApprovalLinkedAccountsStateCopyWithImpl<_ApprovalLinkedAccountsState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ApprovalLinkedAccountsState&&(identical(other.isLinkedLoading, isLinkedLoading) || other.isLinkedLoading == isLinkedLoading)&&(identical(other.linkedError, linkedError) || other.linkedError == linkedError)&&const DeepCollectionEquality().equals(other._linked, _linked)&&(identical(other.isNewLinkedLoading, isNewLinkedLoading) || other.isNewLinkedLoading == isNewLinkedLoading)&&(identical(other.newLinkedError, newLinkedError) || other.newLinkedError == newLinkedError)&&const DeepCollectionEquality().equals(other._newLinked, _newLinked));
}


@override
int get hashCode => Object.hash(runtimeType,isLinkedLoading,linkedError,const DeepCollectionEquality().hash(_linked),isNewLinkedLoading,newLinkedError,const DeepCollectionEquality().hash(_newLinked));

@override
String toString() {
  return 'ApprovalLinkedAccountsState(isLinkedLoading: $isLinkedLoading, linkedError: $linkedError, linked: $linked, isNewLinkedLoading: $isNewLinkedLoading, newLinkedError: $newLinkedError, newLinked: $newLinked)';
}


}

/// @nodoc
abstract mixin class _$ApprovalLinkedAccountsStateCopyWith<$Res> implements $ApprovalLinkedAccountsStateCopyWith<$Res> {
  factory _$ApprovalLinkedAccountsStateCopyWith(_ApprovalLinkedAccountsState value, $Res Function(_ApprovalLinkedAccountsState) _then) = __$ApprovalLinkedAccountsStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLinkedLoading, String linkedError, List<ApprovalLinkedAccount> linked, bool isNewLinkedLoading, String newLinkedError, List<ApprovalNewLinkedAccount> newLinked
});




}
/// @nodoc
class __$ApprovalLinkedAccountsStateCopyWithImpl<$Res>
    implements _$ApprovalLinkedAccountsStateCopyWith<$Res> {
  __$ApprovalLinkedAccountsStateCopyWithImpl(this._self, this._then);

  final _ApprovalLinkedAccountsState _self;
  final $Res Function(_ApprovalLinkedAccountsState) _then;

/// Create a copy of ApprovalLinkedAccountsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLinkedLoading = null,Object? linkedError = null,Object? linked = null,Object? isNewLinkedLoading = null,Object? newLinkedError = null,Object? newLinked = null,}) {
  return _then(_ApprovalLinkedAccountsState(
isLinkedLoading: null == isLinkedLoading ? _self.isLinkedLoading : isLinkedLoading // ignore: cast_nullable_to_non_nullable
as bool,linkedError: null == linkedError ? _self.linkedError : linkedError // ignore: cast_nullable_to_non_nullable
as String,linked: null == linked ? _self._linked : linked // ignore: cast_nullable_to_non_nullable
as List<ApprovalLinkedAccount>,isNewLinkedLoading: null == isNewLinkedLoading ? _self.isNewLinkedLoading : isNewLinkedLoading // ignore: cast_nullable_to_non_nullable
as bool,newLinkedError: null == newLinkedError ? _self.newLinkedError : newLinkedError // ignore: cast_nullable_to_non_nullable
as String,newLinked: null == newLinked ? _self._newLinked : newLinked // ignore: cast_nullable_to_non_nullable
as List<ApprovalNewLinkedAccount>,
  ));
}


}

// dart format on
