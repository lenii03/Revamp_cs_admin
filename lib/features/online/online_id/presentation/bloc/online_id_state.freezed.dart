// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'online_id_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$OnlineIdState {

 OnlineIdStatus get status; List<OnlineUser> get users; List<OnlineUserSuggestion> get suggestions; String get query; int get page; int get pageSize; int get totalItems; int get totalPages; OnlineUser? get selectedUser; String get errorMessage; OnlineIdAction? get action; OnlineIdActionStatus get actionStatus; String get actionTarget; String get actionMessage;/// Set when a reset or link account request fails; the list stays.
 String get actionError; int get actionErrorId;
/// Create a copy of OnlineIdState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OnlineIdStateCopyWith<OnlineIdState> get copyWith => _$OnlineIdStateCopyWithImpl<OnlineIdState>(this as OnlineIdState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OnlineIdState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.users, users)&&const DeepCollectionEquality().equals(other.suggestions, suggestions)&&(identical(other.query, query) || other.query == query)&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize)&&(identical(other.totalItems, totalItems) || other.totalItems == totalItems)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.selectedUser, selectedUser) || other.selectedUser == selectedUser)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.action, action) || other.action == action)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionTarget, actionTarget) || other.actionTarget == actionTarget)&&(identical(other.actionMessage, actionMessage) || other.actionMessage == actionMessage)&&(identical(other.actionError, actionError) || other.actionError == actionError)&&(identical(other.actionErrorId, actionErrorId) || other.actionErrorId == actionErrorId));
}


@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(users),const DeepCollectionEquality().hash(suggestions),query,page,pageSize,totalItems,totalPages,selectedUser,errorMessage,action,actionStatus,actionTarget,actionMessage,actionError,actionErrorId);

@override
String toString() {
  return 'OnlineIdState(status: $status, users: $users, suggestions: $suggestions, query: $query, page: $page, pageSize: $pageSize, totalItems: $totalItems, totalPages: $totalPages, selectedUser: $selectedUser, errorMessage: $errorMessage, action: $action, actionStatus: $actionStatus, actionTarget: $actionTarget, actionMessage: $actionMessage, actionError: $actionError, actionErrorId: $actionErrorId)';
}


}

/// @nodoc
abstract mixin class $OnlineIdStateCopyWith<$Res>  {
  factory $OnlineIdStateCopyWith(OnlineIdState value, $Res Function(OnlineIdState) _then) = _$OnlineIdStateCopyWithImpl;
@useResult
$Res call({
 OnlineIdStatus status, List<OnlineUser> users, List<OnlineUserSuggestion> suggestions, String query, int page, int pageSize, int totalItems, int totalPages, OnlineUser? selectedUser, String errorMessage, OnlineIdAction? action, OnlineIdActionStatus actionStatus, String actionTarget, String actionMessage, String actionError, int actionErrorId
});




}
/// @nodoc
class _$OnlineIdStateCopyWithImpl<$Res>
    implements $OnlineIdStateCopyWith<$Res> {
  _$OnlineIdStateCopyWithImpl(this._self, this._then);

  final OnlineIdState _self;
  final $Res Function(OnlineIdState) _then;

/// Create a copy of OnlineIdState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? users = null,Object? suggestions = null,Object? query = null,Object? page = null,Object? pageSize = null,Object? totalItems = null,Object? totalPages = null,Object? selectedUser = freezed,Object? errorMessage = null,Object? action = freezed,Object? actionStatus = null,Object? actionTarget = null,Object? actionMessage = null,Object? actionError = null,Object? actionErrorId = null,}) {
  return _then(OnlineIdState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as OnlineIdStatus,users: null == users ? _self.users : users // ignore: cast_nullable_to_non_nullable
as List<OnlineUser>,suggestions: null == suggestions ? _self.suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<OnlineUserSuggestion>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,pageSize: null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,totalItems: null == totalItems ? _self.totalItems : totalItems // ignore: cast_nullable_to_non_nullable
as int,totalPages: null == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as int,selectedUser: freezed == selectedUser ? _self.selectedUser : selectedUser // ignore: cast_nullable_to_non_nullable
as OnlineUser?,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as OnlineIdAction?,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as OnlineIdActionStatus,actionTarget: null == actionTarget ? _self.actionTarget : actionTarget // ignore: cast_nullable_to_non_nullable
as String,actionMessage: null == actionMessage ? _self.actionMessage : actionMessage // ignore: cast_nullable_to_non_nullable
as String,actionError: null == actionError ? _self.actionError : actionError // ignore: cast_nullable_to_non_nullable
as String,actionErrorId: null == actionErrorId ? _self.actionErrorId : actionErrorId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [OnlineIdState].
extension OnlineIdStatePatterns on OnlineIdState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OnlineIdState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OnlineIdState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OnlineIdState value)  $default,){
final _that = this;
switch (_that) {
case _OnlineIdState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OnlineIdState value)?  $default,){
final _that = this;
switch (_that) {
case _OnlineIdState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( OnlineIdStatus status,  List<OnlineUser> users,  List<OnlineUserSuggestion> suggestions,  String query,  int page,  int pageSize,  int totalItems,  int totalPages,  OnlineUser? selectedUser,  String errorMessage,  OnlineIdAction? action,  OnlineIdActionStatus actionStatus,  String actionTarget,  String actionMessage,  String actionError,  int actionErrorId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OnlineIdState() when $default != null:
return $default(_that.status,_that.users,_that.suggestions,_that.query,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.selectedUser,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionMessage,_that.actionError,_that.actionErrorId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( OnlineIdStatus status,  List<OnlineUser> users,  List<OnlineUserSuggestion> suggestions,  String query,  int page,  int pageSize,  int totalItems,  int totalPages,  OnlineUser? selectedUser,  String errorMessage,  OnlineIdAction? action,  OnlineIdActionStatus actionStatus,  String actionTarget,  String actionMessage,  String actionError,  int actionErrorId)  $default,) {final _that = this;
switch (_that) {
case _OnlineIdState():
return $default(_that.status,_that.users,_that.suggestions,_that.query,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.selectedUser,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionMessage,_that.actionError,_that.actionErrorId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( OnlineIdStatus status,  List<OnlineUser> users,  List<OnlineUserSuggestion> suggestions,  String query,  int page,  int pageSize,  int totalItems,  int totalPages,  OnlineUser? selectedUser,  String errorMessage,  OnlineIdAction? action,  OnlineIdActionStatus actionStatus,  String actionTarget,  String actionMessage,  String actionError,  int actionErrorId)?  $default,) {final _that = this;
switch (_that) {
case _OnlineIdState() when $default != null:
return $default(_that.status,_that.users,_that.suggestions,_that.query,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.selectedUser,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionMessage,_that.actionError,_that.actionErrorId);case _:
  return null;

}
}

}

/// @nodoc


class _OnlineIdState extends OnlineIdState {
  const _OnlineIdState({this.status = OnlineIdStatus.initial,  List<OnlineUser> users = const <OnlineUser>[],  List<OnlineUserSuggestion> suggestions = const <OnlineUserSuggestion>[], this.query = '', this.page = 1, this.pageSize = 30, this.totalItems = 0, this.totalPages = 0, this.selectedUser, this.errorMessage = '', this.action, this.actionStatus = OnlineIdActionStatus.idle, this.actionTarget = '', this.actionMessage = '', this.actionError = '', this.actionErrorId = 0}): _users = users,_suggestions = suggestions,super._();
  

@override@JsonKey() final  OnlineIdStatus status;
 final  List<OnlineUser> _users;
@override@JsonKey() List<OnlineUser> get users {
  if (_users is EqualUnmodifiableListView) return _users;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_users);
}

 final  List<OnlineUserSuggestion> _suggestions;
@override@JsonKey() List<OnlineUserSuggestion> get suggestions {
  if (_suggestions is EqualUnmodifiableListView) return _suggestions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_suggestions);
}

@override@JsonKey() final  String query;
@override@JsonKey() final  int page;
@override@JsonKey() final  int pageSize;
@override@JsonKey() final  int totalItems;
@override@JsonKey() final  int totalPages;
@override final  OnlineUser? selectedUser;
@override@JsonKey() final  String errorMessage;
@override final  OnlineIdAction? action;
@override@JsonKey() final  OnlineIdActionStatus actionStatus;
@override@JsonKey() final  String actionTarget;
@override@JsonKey() final  String actionMessage;
/// Set when a reset or link account request fails; the list stays.
@override@JsonKey() final  String actionError;
@override@JsonKey() final  int actionErrorId;

/// Create a copy of OnlineIdState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OnlineIdStateCopyWith<_OnlineIdState> get copyWith => __$OnlineIdStateCopyWithImpl<_OnlineIdState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OnlineIdState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other._users, _users)&&const DeepCollectionEquality().equals(other._suggestions, _suggestions)&&(identical(other.query, query) || other.query == query)&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize)&&(identical(other.totalItems, totalItems) || other.totalItems == totalItems)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.selectedUser, selectedUser) || other.selectedUser == selectedUser)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.action, action) || other.action == action)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionTarget, actionTarget) || other.actionTarget == actionTarget)&&(identical(other.actionMessage, actionMessage) || other.actionMessage == actionMessage)&&(identical(other.actionError, actionError) || other.actionError == actionError)&&(identical(other.actionErrorId, actionErrorId) || other.actionErrorId == actionErrorId));
}


@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(_users),const DeepCollectionEquality().hash(_suggestions),query,page,pageSize,totalItems,totalPages,selectedUser,errorMessage,action,actionStatus,actionTarget,actionMessage,actionError,actionErrorId);

@override
String toString() {
  return 'OnlineIdState(status: $status, users: $users, suggestions: $suggestions, query: $query, page: $page, pageSize: $pageSize, totalItems: $totalItems, totalPages: $totalPages, selectedUser: $selectedUser, errorMessage: $errorMessage, action: $action, actionStatus: $actionStatus, actionTarget: $actionTarget, actionMessage: $actionMessage, actionError: $actionError, actionErrorId: $actionErrorId)';
}


}

/// @nodoc
abstract mixin class _$OnlineIdStateCopyWith<$Res> implements $OnlineIdStateCopyWith<$Res> {
  factory _$OnlineIdStateCopyWith(_OnlineIdState value, $Res Function(_OnlineIdState) _then) = __$OnlineIdStateCopyWithImpl;
@override @useResult
$Res call({
 OnlineIdStatus status, List<OnlineUser> users, List<OnlineUserSuggestion> suggestions, String query, int page, int pageSize, int totalItems, int totalPages, OnlineUser? selectedUser, String errorMessage, OnlineIdAction? action, OnlineIdActionStatus actionStatus, String actionTarget, String actionMessage, String actionError, int actionErrorId
});




}
/// @nodoc
class __$OnlineIdStateCopyWithImpl<$Res>
    implements _$OnlineIdStateCopyWith<$Res> {
  __$OnlineIdStateCopyWithImpl(this._self, this._then);

  final _OnlineIdState _self;
  final $Res Function(_OnlineIdState) _then;

/// Create a copy of OnlineIdState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? users = null,Object? suggestions = null,Object? query = null,Object? page = null,Object? pageSize = null,Object? totalItems = null,Object? totalPages = null,Object? selectedUser = freezed,Object? errorMessage = null,Object? action = freezed,Object? actionStatus = null,Object? actionTarget = null,Object? actionMessage = null,Object? actionError = null,Object? actionErrorId = null,}) {
  return _then(_OnlineIdState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as OnlineIdStatus,users: null == users ? _self._users : users // ignore: cast_nullable_to_non_nullable
as List<OnlineUser>,suggestions: null == suggestions ? _self._suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<OnlineUserSuggestion>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,pageSize: null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,totalItems: null == totalItems ? _self.totalItems : totalItems // ignore: cast_nullable_to_non_nullable
as int,totalPages: null == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as int,selectedUser: freezed == selectedUser ? _self.selectedUser : selectedUser // ignore: cast_nullable_to_non_nullable
as OnlineUser?,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as OnlineIdAction?,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as OnlineIdActionStatus,actionTarget: null == actionTarget ? _self.actionTarget : actionTarget // ignore: cast_nullable_to_non_nullable
as String,actionMessage: null == actionMessage ? _self.actionMessage : actionMessage // ignore: cast_nullable_to_non_nullable
as String,actionError: null == actionError ? _self.actionError : actionError // ignore: cast_nullable_to_non_nullable
as String,actionErrorId: null == actionErrorId ? _self.actionErrorId : actionErrorId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
