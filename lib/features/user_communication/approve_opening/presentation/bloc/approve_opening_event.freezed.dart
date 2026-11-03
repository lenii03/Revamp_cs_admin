// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'approve_opening_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ApproveOpeningEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApproveOpeningEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ApproveOpeningEvent()';
}


}

/// @nodoc
class $ApproveOpeningEventCopyWith<$Res>  {
$ApproveOpeningEventCopyWith(ApproveOpeningEvent _, $Res Function(ApproveOpeningEvent) __);
}


/// Adds pattern-matching-related methods to [ApproveOpeningEvent].
extension ApproveOpeningEventPatterns on ApproveOpeningEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( AddToStaging value)?  addToStaging,TResult Function( RemoveSelectedAccount value)?  removeSelected,TResult Function( ClearStaging value)?  clearStaging,TResult Function( SelectStagedAccount value)?  selectAccount,TResult Function( SendEmailToSelected value)?  sendSelected,TResult Function( SendEmailToAll value)?  sendToAll,required TResult orElse(),}){
final _that = this;
switch (_that) {
case AddToStaging() when addToStaging != null:
return addToStaging(_that);case RemoveSelectedAccount() when removeSelected != null:
return removeSelected(_that);case ClearStaging() when clearStaging != null:
return clearStaging(_that);case SelectStagedAccount() when selectAccount != null:
return selectAccount(_that);case SendEmailToSelected() when sendSelected != null:
return sendSelected(_that);case SendEmailToAll() when sendToAll != null:
return sendToAll(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( AddToStaging value)  addToStaging,required TResult Function( RemoveSelectedAccount value)  removeSelected,required TResult Function( ClearStaging value)  clearStaging,required TResult Function( SelectStagedAccount value)  selectAccount,required TResult Function( SendEmailToSelected value)  sendSelected,required TResult Function( SendEmailToAll value)  sendToAll,}){
final _that = this;
switch (_that) {
case AddToStaging():
return addToStaging(_that);case RemoveSelectedAccount():
return removeSelected(_that);case ClearStaging():
return clearStaging(_that);case SelectStagedAccount():
return selectAccount(_that);case SendEmailToSelected():
return sendSelected(_that);case SendEmailToAll():
return sendToAll(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( AddToStaging value)?  addToStaging,TResult? Function( RemoveSelectedAccount value)?  removeSelected,TResult? Function( ClearStaging value)?  clearStaging,TResult? Function( SelectStagedAccount value)?  selectAccount,TResult? Function( SendEmailToSelected value)?  sendSelected,TResult? Function( SendEmailToAll value)?  sendToAll,}){
final _that = this;
switch (_that) {
case AddToStaging() when addToStaging != null:
return addToStaging(_that);case RemoveSelectedAccount() when removeSelected != null:
return removeSelected(_that);case ClearStaging() when clearStaging != null:
return clearStaging(_that);case SelectStagedAccount() when selectAccount != null:
return selectAccount(_that);case SendEmailToSelected() when sendSelected != null:
return sendSelected(_that);case SendEmailToAll() when sendToAll != null:
return sendToAll(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( OpeningAccount account)?  addToStaging,TResult Function()?  removeSelected,TResult Function()?  clearStaging,TResult Function( OpeningAccount? account)?  selectAccount,TResult Function()?  sendSelected,TResult Function()?  sendToAll,required TResult orElse(),}) {final _that = this;
switch (_that) {
case AddToStaging() when addToStaging != null:
return addToStaging(_that.account);case RemoveSelectedAccount() when removeSelected != null:
return removeSelected();case ClearStaging() when clearStaging != null:
return clearStaging();case SelectStagedAccount() when selectAccount != null:
return selectAccount(_that.account);case SendEmailToSelected() when sendSelected != null:
return sendSelected();case SendEmailToAll() when sendToAll != null:
return sendToAll();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( OpeningAccount account)  addToStaging,required TResult Function()  removeSelected,required TResult Function()  clearStaging,required TResult Function( OpeningAccount? account)  selectAccount,required TResult Function()  sendSelected,required TResult Function()  sendToAll,}) {final _that = this;
switch (_that) {
case AddToStaging():
return addToStaging(_that.account);case RemoveSelectedAccount():
return removeSelected();case ClearStaging():
return clearStaging();case SelectStagedAccount():
return selectAccount(_that.account);case SendEmailToSelected():
return sendSelected();case SendEmailToAll():
return sendToAll();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( OpeningAccount account)?  addToStaging,TResult? Function()?  removeSelected,TResult? Function()?  clearStaging,TResult? Function( OpeningAccount? account)?  selectAccount,TResult? Function()?  sendSelected,TResult? Function()?  sendToAll,}) {final _that = this;
switch (_that) {
case AddToStaging() when addToStaging != null:
return addToStaging(_that.account);case RemoveSelectedAccount() when removeSelected != null:
return removeSelected();case ClearStaging() when clearStaging != null:
return clearStaging();case SelectStagedAccount() when selectAccount != null:
return selectAccount(_that.account);case SendEmailToSelected() when sendSelected != null:
return sendSelected();case SendEmailToAll() when sendToAll != null:
return sendToAll();case _:
  return null;

}
}

}

/// @nodoc


class AddToStaging implements ApproveOpeningEvent {
  const AddToStaging(this.account);
  

 final  OpeningAccount account;

/// Create a copy of ApproveOpeningEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddToStagingCopyWith<AddToStaging> get copyWith => _$AddToStagingCopyWithImpl<AddToStaging>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddToStaging&&(identical(other.account, account) || other.account == account));
}


@override
int get hashCode => Object.hash(runtimeType,account);

@override
String toString() {
  return 'ApproveOpeningEvent.addToStaging(account: $account)';
}


}

/// @nodoc
abstract mixin class $AddToStagingCopyWith<$Res> implements $ApproveOpeningEventCopyWith<$Res> {
  factory $AddToStagingCopyWith(AddToStaging value, $Res Function(AddToStaging) _then) = _$AddToStagingCopyWithImpl;
@useResult
$Res call({
 OpeningAccount account
});




}
/// @nodoc
class _$AddToStagingCopyWithImpl<$Res>
    implements $AddToStagingCopyWith<$Res> {
  _$AddToStagingCopyWithImpl(this._self, this._then);

  final AddToStaging _self;
  final $Res Function(AddToStaging) _then;

/// Create a copy of ApproveOpeningEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? account = null,}) {
  return _then(AddToStaging(
null == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as OpeningAccount,
  ));
}


}

/// @nodoc


class RemoveSelectedAccount implements ApproveOpeningEvent {
  const RemoveSelectedAccount();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RemoveSelectedAccount);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ApproveOpeningEvent.removeSelected()';
}


}




/// @nodoc


class ClearStaging implements ApproveOpeningEvent {
  const ClearStaging();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClearStaging);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ApproveOpeningEvent.clearStaging()';
}


}




/// @nodoc


class SelectStagedAccount implements ApproveOpeningEvent {
  const SelectStagedAccount(this.account);
  

 final  OpeningAccount? account;

/// Create a copy of ApproveOpeningEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SelectStagedAccountCopyWith<SelectStagedAccount> get copyWith => _$SelectStagedAccountCopyWithImpl<SelectStagedAccount>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SelectStagedAccount&&(identical(other.account, account) || other.account == account));
}


@override
int get hashCode => Object.hash(runtimeType,account);

@override
String toString() {
  return 'ApproveOpeningEvent.selectAccount(account: $account)';
}


}

/// @nodoc
abstract mixin class $SelectStagedAccountCopyWith<$Res> implements $ApproveOpeningEventCopyWith<$Res> {
  factory $SelectStagedAccountCopyWith(SelectStagedAccount value, $Res Function(SelectStagedAccount) _then) = _$SelectStagedAccountCopyWithImpl;
@useResult
$Res call({
 OpeningAccount? account
});




}
/// @nodoc
class _$SelectStagedAccountCopyWithImpl<$Res>
    implements $SelectStagedAccountCopyWith<$Res> {
  _$SelectStagedAccountCopyWithImpl(this._self, this._then);

  final SelectStagedAccount _self;
  final $Res Function(SelectStagedAccount) _then;

/// Create a copy of ApproveOpeningEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? account = freezed,}) {
  return _then(SelectStagedAccount(
freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as OpeningAccount?,
  ));
}


}

/// @nodoc


class SendEmailToSelected implements ApproveOpeningEvent {
  const SendEmailToSelected();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SendEmailToSelected);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ApproveOpeningEvent.sendSelected()';
}


}




/// @nodoc


class SendEmailToAll implements ApproveOpeningEvent {
  const SendEmailToAll();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SendEmailToAll);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ApproveOpeningEvent.sendToAll()';
}


}




// dart format on
