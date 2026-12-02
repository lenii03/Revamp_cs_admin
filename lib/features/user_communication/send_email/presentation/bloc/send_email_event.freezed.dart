// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'send_email_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SendEmailForgotEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SendEmailForgotEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SendEmailForgotEvent()';
}


}

/// @nodoc
class $SendEmailForgotEventCopyWith<$Res>  {
$SendEmailForgotEventCopyWith(SendEmailForgotEvent _, $Res Function(SendEmailForgotEvent) __);
}


/// Adds pattern-matching-related methods to [SendEmailForgotEvent].
extension SendEmailForgotEventPatterns on SendEmailForgotEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( FetchSendEmailData value)?  fetch,TResult Function( ClearPendingRequests value)?  clearPending,TResult Function( SendForgotEmail value)?  send,required TResult orElse(),}){
final _that = this;
switch (_that) {
case FetchSendEmailData() when fetch != null:
return fetch(_that);case ClearPendingRequests() when clearPending != null:
return clearPending(_that);case SendForgotEmail() when send != null:
return send(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( FetchSendEmailData value)  fetch,required TResult Function( ClearPendingRequests value)  clearPending,required TResult Function( SendForgotEmail value)  send,}){
final _that = this;
switch (_that) {
case FetchSendEmailData():
return fetch(_that);case ClearPendingRequests():
return clearPending(_that);case SendForgotEmail():
return send(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( FetchSendEmailData value)?  fetch,TResult? Function( ClearPendingRequests value)?  clearPending,TResult? Function( SendForgotEmail value)?  send,}){
final _that = this;
switch (_that) {
case FetchSendEmailData() when fetch != null:
return fetch(_that);case ClearPendingRequests() when clearPending != null:
return clearPending(_that);case SendForgotEmail() when send != null:
return send(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  fetch,TResult Function()?  clearPending,TResult Function( ForgotEmailRequest request)?  send,required TResult orElse(),}) {final _that = this;
switch (_that) {
case FetchSendEmailData() when fetch != null:
return fetch();case ClearPendingRequests() when clearPending != null:
return clearPending();case SendForgotEmail() when send != null:
return send(_that.request);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  fetch,required TResult Function()  clearPending,required TResult Function( ForgotEmailRequest request)  send,}) {final _that = this;
switch (_that) {
case FetchSendEmailData():
return fetch();case ClearPendingRequests():
return clearPending();case SendForgotEmail():
return send(_that.request);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  fetch,TResult? Function()?  clearPending,TResult? Function( ForgotEmailRequest request)?  send,}) {final _that = this;
switch (_that) {
case FetchSendEmailData() when fetch != null:
return fetch();case ClearPendingRequests() when clearPending != null:
return clearPending();case SendForgotEmail() when send != null:
return send(_that.request);case _:
  return null;

}
}

}

/// @nodoc


class FetchSendEmailData implements SendEmailForgotEvent {
  const FetchSendEmailData();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FetchSendEmailData);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SendEmailForgotEvent.fetch()';
}


}




/// @nodoc


class ClearPendingRequests implements SendEmailForgotEvent {
  const ClearPendingRequests();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClearPendingRequests);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SendEmailForgotEvent.clearPending()';
}


}




/// @nodoc


class SendForgotEmail implements SendEmailForgotEvent {
  const SendForgotEmail(this.request);
  

 final  ForgotEmailRequest request;

/// Create a copy of SendEmailForgotEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SendForgotEmailCopyWith<SendForgotEmail> get copyWith => _$SendForgotEmailCopyWithImpl<SendForgotEmail>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SendForgotEmail&&(identical(other.request, request) || other.request == request));
}


@override
int get hashCode => Object.hash(runtimeType,request);

@override
String toString() {
  return 'SendEmailForgotEvent.send(request: $request)';
}


}

/// @nodoc
abstract mixin class $SendForgotEmailCopyWith<$Res> implements $SendEmailForgotEventCopyWith<$Res> {
  factory $SendForgotEmailCopyWith(SendForgotEmail value, $Res Function(SendForgotEmail) _then) = _$SendForgotEmailCopyWithImpl;
@useResult
$Res call({
 ForgotEmailRequest request
});




}
/// @nodoc
class _$SendForgotEmailCopyWithImpl<$Res>
    implements $SendForgotEmailCopyWith<$Res> {
  _$SendForgotEmailCopyWithImpl(this._self, this._then);

  final SendForgotEmail _self;
  final $Res Function(SendForgotEmail) _then;

/// Create a copy of SendEmailForgotEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? request = null,}) {
  return _then(SendForgotEmail(
null == request ? _self.request : request // ignore: cast_nullable_to_non_nullable
as ForgotEmailRequest,
  ));
}


}

// dart format on
