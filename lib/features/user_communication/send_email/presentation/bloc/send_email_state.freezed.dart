// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'send_email_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SendEmailForgotState {

 SendEmailForgotStatus get status; List<ForgotEmailRequest> get dataList; String get errorMessage; SendEmailForgotAction? get action; SendEmailForgotActionStatus get actionStatus; ForgotEmailRequest? get actionTarget; String get actionMessage;
/// Create a copy of SendEmailForgotState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SendEmailForgotStateCopyWith<SendEmailForgotState> get copyWith => _$SendEmailForgotStateCopyWithImpl<SendEmailForgotState>(this as SendEmailForgotState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SendEmailForgotState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.dataList, dataList)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.action, action) || other.action == action)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionTarget, actionTarget) || other.actionTarget == actionTarget)&&(identical(other.actionMessage, actionMessage) || other.actionMessage == actionMessage));
}


@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(dataList),errorMessage,action,actionStatus,actionTarget,actionMessage);

@override
String toString() {
  return 'SendEmailForgotState(status: $status, dataList: $dataList, errorMessage: $errorMessage, action: $action, actionStatus: $actionStatus, actionTarget: $actionTarget, actionMessage: $actionMessage)';
}


}

/// @nodoc
abstract mixin class $SendEmailForgotStateCopyWith<$Res>  {
  factory $SendEmailForgotStateCopyWith(SendEmailForgotState value, $Res Function(SendEmailForgotState) _then) = _$SendEmailForgotStateCopyWithImpl;
@useResult
$Res call({
 SendEmailForgotStatus status, List<ForgotEmailRequest> dataList, String errorMessage, SendEmailForgotAction? action, SendEmailForgotActionStatus actionStatus, ForgotEmailRequest? actionTarget, String actionMessage
});




}
/// @nodoc
class _$SendEmailForgotStateCopyWithImpl<$Res>
    implements $SendEmailForgotStateCopyWith<$Res> {
  _$SendEmailForgotStateCopyWithImpl(this._self, this._then);

  final SendEmailForgotState _self;
  final $Res Function(SendEmailForgotState) _then;

/// Create a copy of SendEmailForgotState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? dataList = null,Object? errorMessage = null,Object? action = freezed,Object? actionStatus = null,Object? actionTarget = freezed,Object? actionMessage = null,}) {
  return _then(SendEmailForgotState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SendEmailForgotStatus,dataList: null == dataList ? _self.dataList : dataList // ignore: cast_nullable_to_non_nullable
as List<ForgotEmailRequest>,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as SendEmailForgotAction?,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as SendEmailForgotActionStatus,actionTarget: freezed == actionTarget ? _self.actionTarget : actionTarget // ignore: cast_nullable_to_non_nullable
as ForgotEmailRequest?,actionMessage: null == actionMessage ? _self.actionMessage : actionMessage // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SendEmailForgotState].
extension SendEmailForgotStatePatterns on SendEmailForgotState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SendEmailForgotState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SendEmailForgotState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SendEmailForgotState value)  $default,){
final _that = this;
switch (_that) {
case _SendEmailForgotState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SendEmailForgotState value)?  $default,){
final _that = this;
switch (_that) {
case _SendEmailForgotState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SendEmailForgotStatus status,  List<ForgotEmailRequest> dataList,  String errorMessage,  SendEmailForgotAction? action,  SendEmailForgotActionStatus actionStatus,  ForgotEmailRequest? actionTarget,  String actionMessage)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SendEmailForgotState() when $default != null:
return $default(_that.status,_that.dataList,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionMessage);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SendEmailForgotStatus status,  List<ForgotEmailRequest> dataList,  String errorMessage,  SendEmailForgotAction? action,  SendEmailForgotActionStatus actionStatus,  ForgotEmailRequest? actionTarget,  String actionMessage)  $default,) {final _that = this;
switch (_that) {
case _SendEmailForgotState():
return $default(_that.status,_that.dataList,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionMessage);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SendEmailForgotStatus status,  List<ForgotEmailRequest> dataList,  String errorMessage,  SendEmailForgotAction? action,  SendEmailForgotActionStatus actionStatus,  ForgotEmailRequest? actionTarget,  String actionMessage)?  $default,) {final _that = this;
switch (_that) {
case _SendEmailForgotState() when $default != null:
return $default(_that.status,_that.dataList,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionMessage);case _:
  return null;

}
}

}

/// @nodoc


class _SendEmailForgotState extends SendEmailForgotState {
  const _SendEmailForgotState({this.status = SendEmailForgotStatus.initial,  List<ForgotEmailRequest> dataList = const <ForgotEmailRequest>[], this.errorMessage = '', this.action, this.actionStatus = SendEmailForgotActionStatus.idle, this.actionTarget, this.actionMessage = ''}): _dataList = dataList,super._();
  

@override@JsonKey() final  SendEmailForgotStatus status;
 final  List<ForgotEmailRequest> _dataList;
@override@JsonKey() List<ForgotEmailRequest> get dataList {
  if (_dataList is EqualUnmodifiableListView) return _dataList;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dataList);
}

@override@JsonKey() final  String errorMessage;
@override final  SendEmailForgotAction? action;
@override@JsonKey() final  SendEmailForgotActionStatus actionStatus;
@override final  ForgotEmailRequest? actionTarget;
@override@JsonKey() final  String actionMessage;

/// Create a copy of SendEmailForgotState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SendEmailForgotStateCopyWith<_SendEmailForgotState> get copyWith => __$SendEmailForgotStateCopyWithImpl<_SendEmailForgotState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SendEmailForgotState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other._dataList, _dataList)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.action, action) || other.action == action)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionTarget, actionTarget) || other.actionTarget == actionTarget)&&(identical(other.actionMessage, actionMessage) || other.actionMessage == actionMessage));
}


@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(_dataList),errorMessage,action,actionStatus,actionTarget,actionMessage);

@override
String toString() {
  return 'SendEmailForgotState(status: $status, dataList: $dataList, errorMessage: $errorMessage, action: $action, actionStatus: $actionStatus, actionTarget: $actionTarget, actionMessage: $actionMessage)';
}


}

/// @nodoc
abstract mixin class _$SendEmailForgotStateCopyWith<$Res> implements $SendEmailForgotStateCopyWith<$Res> {
  factory _$SendEmailForgotStateCopyWith(_SendEmailForgotState value, $Res Function(_SendEmailForgotState) _then) = __$SendEmailForgotStateCopyWithImpl;
@override @useResult
$Res call({
 SendEmailForgotStatus status, List<ForgotEmailRequest> dataList, String errorMessage, SendEmailForgotAction? action, SendEmailForgotActionStatus actionStatus, ForgotEmailRequest? actionTarget, String actionMessage
});




}
/// @nodoc
class __$SendEmailForgotStateCopyWithImpl<$Res>
    implements _$SendEmailForgotStateCopyWith<$Res> {
  __$SendEmailForgotStateCopyWithImpl(this._self, this._then);

  final _SendEmailForgotState _self;
  final $Res Function(_SendEmailForgotState) _then;

/// Create a copy of SendEmailForgotState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? dataList = null,Object? errorMessage = null,Object? action = freezed,Object? actionStatus = null,Object? actionTarget = freezed,Object? actionMessage = null,}) {
  return _then(_SendEmailForgotState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SendEmailForgotStatus,dataList: null == dataList ? _self._dataList : dataList // ignore: cast_nullable_to_non_nullable
as List<ForgotEmailRequest>,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as SendEmailForgotAction?,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as SendEmailForgotActionStatus,actionTarget: freezed == actionTarget ? _self.actionTarget : actionTarget // ignore: cast_nullable_to_non_nullable
as ForgotEmailRequest?,actionMessage: null == actionMessage ? _self.actionMessage : actionMessage // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
