// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'manage_cs_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ManageCsState {

 ManageCsStatus get status; List<ManageCsUser> get csUsers; List<CsUserSuggestion> get suggestions; String get query; int get page; int get pageSize; int get totalItems; int get totalPages; String get errorMessage; ManageCsAction? get action; ManageCsActionStatus get actionStatus; String get actionTarget; String get actionError;
/// Create a copy of ManageCsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ManageCsStateCopyWith<ManageCsState> get copyWith => _$ManageCsStateCopyWithImpl<ManageCsState>(this as ManageCsState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ManageCsState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.csUsers, csUsers)&&const DeepCollectionEquality().equals(other.suggestions, suggestions)&&(identical(other.query, query) || other.query == query)&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize)&&(identical(other.totalItems, totalItems) || other.totalItems == totalItems)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.action, action) || other.action == action)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionTarget, actionTarget) || other.actionTarget == actionTarget)&&(identical(other.actionError, actionError) || other.actionError == actionError));
}


@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(csUsers),const DeepCollectionEquality().hash(suggestions),query,page,pageSize,totalItems,totalPages,errorMessage,action,actionStatus,actionTarget,actionError);

@override
String toString() {
  return 'ManageCsState(status: $status, csUsers: $csUsers, suggestions: $suggestions, query: $query, page: $page, pageSize: $pageSize, totalItems: $totalItems, totalPages: $totalPages, errorMessage: $errorMessage, action: $action, actionStatus: $actionStatus, actionTarget: $actionTarget, actionError: $actionError)';
}


}

/// @nodoc
abstract mixin class $ManageCsStateCopyWith<$Res>  {
  factory $ManageCsStateCopyWith(ManageCsState value, $Res Function(ManageCsState) _then) = _$ManageCsStateCopyWithImpl;
@useResult
$Res call({
 ManageCsStatus status, List<ManageCsUser> csUsers, List<CsUserSuggestion> suggestions, String query, int page, int pageSize, int totalItems, int totalPages, String errorMessage, ManageCsAction? action, ManageCsActionStatus actionStatus, String actionTarget, String actionError
});




}
/// @nodoc
class _$ManageCsStateCopyWithImpl<$Res>
    implements $ManageCsStateCopyWith<$Res> {
  _$ManageCsStateCopyWithImpl(this._self, this._then);

  final ManageCsState _self;
  final $Res Function(ManageCsState) _then;

/// Create a copy of ManageCsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? csUsers = null,Object? suggestions = null,Object? query = null,Object? page = null,Object? pageSize = null,Object? totalItems = null,Object? totalPages = null,Object? errorMessage = null,Object? action = freezed,Object? actionStatus = null,Object? actionTarget = null,Object? actionError = null,}) {
  return _then(ManageCsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ManageCsStatus,csUsers: null == csUsers ? _self.csUsers : csUsers // ignore: cast_nullable_to_non_nullable
as List<ManageCsUser>,suggestions: null == suggestions ? _self.suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<CsUserSuggestion>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,pageSize: null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,totalItems: null == totalItems ? _self.totalItems : totalItems // ignore: cast_nullable_to_non_nullable
as int,totalPages: null == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as int,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as ManageCsAction?,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as ManageCsActionStatus,actionTarget: null == actionTarget ? _self.actionTarget : actionTarget // ignore: cast_nullable_to_non_nullable
as String,actionError: null == actionError ? _self.actionError : actionError // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ManageCsState].
extension ManageCsStatePatterns on ManageCsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ManageCsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ManageCsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ManageCsState value)  $default,){
final _that = this;
switch (_that) {
case _ManageCsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ManageCsState value)?  $default,){
final _that = this;
switch (_that) {
case _ManageCsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ManageCsStatus status,  List<ManageCsUser> csUsers,  List<CsUserSuggestion> suggestions,  String query,  int page,  int pageSize,  int totalItems,  int totalPages,  String errorMessage,  ManageCsAction? action,  ManageCsActionStatus actionStatus,  String actionTarget,  String actionError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ManageCsState() when $default != null:
return $default(_that.status,_that.csUsers,_that.suggestions,_that.query,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ManageCsStatus status,  List<ManageCsUser> csUsers,  List<CsUserSuggestion> suggestions,  String query,  int page,  int pageSize,  int totalItems,  int totalPages,  String errorMessage,  ManageCsAction? action,  ManageCsActionStatus actionStatus,  String actionTarget,  String actionError)  $default,) {final _that = this;
switch (_that) {
case _ManageCsState():
return $default(_that.status,_that.csUsers,_that.suggestions,_that.query,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ManageCsStatus status,  List<ManageCsUser> csUsers,  List<CsUserSuggestion> suggestions,  String query,  int page,  int pageSize,  int totalItems,  int totalPages,  String errorMessage,  ManageCsAction? action,  ManageCsActionStatus actionStatus,  String actionTarget,  String actionError)?  $default,) {final _that = this;
switch (_that) {
case _ManageCsState() when $default != null:
return $default(_that.status,_that.csUsers,_that.suggestions,_that.query,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionError);case _:
  return null;

}
}

}

/// @nodoc


class _ManageCsState extends ManageCsState {
  const _ManageCsState({this.status = ManageCsStatus.initial,  List<ManageCsUser> csUsers = const <ManageCsUser>[],  List<CsUserSuggestion> suggestions = const <CsUserSuggestion>[], this.query = '', this.page = 1, this.pageSize = 30, this.totalItems = 0, this.totalPages = 0, this.errorMessage = '', this.action, this.actionStatus = ManageCsActionStatus.idle, this.actionTarget = '', this.actionError = ''}): _csUsers = csUsers,_suggestions = suggestions,super._();
  

@override@JsonKey() final  ManageCsStatus status;
 final  List<ManageCsUser> _csUsers;
@override@JsonKey() List<ManageCsUser> get csUsers {
  if (_csUsers is EqualUnmodifiableListView) return _csUsers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_csUsers);
}

 final  List<CsUserSuggestion> _suggestions;
@override@JsonKey() List<CsUserSuggestion> get suggestions {
  if (_suggestions is EqualUnmodifiableListView) return _suggestions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_suggestions);
}

@override@JsonKey() final  String query;
@override@JsonKey() final  int page;
@override@JsonKey() final  int pageSize;
@override@JsonKey() final  int totalItems;
@override@JsonKey() final  int totalPages;
@override@JsonKey() final  String errorMessage;
@override final  ManageCsAction? action;
@override@JsonKey() final  ManageCsActionStatus actionStatus;
@override@JsonKey() final  String actionTarget;
@override@JsonKey() final  String actionError;

/// Create a copy of ManageCsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ManageCsStateCopyWith<_ManageCsState> get copyWith => __$ManageCsStateCopyWithImpl<_ManageCsState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ManageCsState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other._csUsers, _csUsers)&&const DeepCollectionEquality().equals(other._suggestions, _suggestions)&&(identical(other.query, query) || other.query == query)&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize)&&(identical(other.totalItems, totalItems) || other.totalItems == totalItems)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.action, action) || other.action == action)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionTarget, actionTarget) || other.actionTarget == actionTarget)&&(identical(other.actionError, actionError) || other.actionError == actionError));
}


@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(_csUsers),const DeepCollectionEquality().hash(_suggestions),query,page,pageSize,totalItems,totalPages,errorMessage,action,actionStatus,actionTarget,actionError);

@override
String toString() {
  return 'ManageCsState(status: $status, csUsers: $csUsers, suggestions: $suggestions, query: $query, page: $page, pageSize: $pageSize, totalItems: $totalItems, totalPages: $totalPages, errorMessage: $errorMessage, action: $action, actionStatus: $actionStatus, actionTarget: $actionTarget, actionError: $actionError)';
}


}

/// @nodoc
abstract mixin class _$ManageCsStateCopyWith<$Res> implements $ManageCsStateCopyWith<$Res> {
  factory _$ManageCsStateCopyWith(_ManageCsState value, $Res Function(_ManageCsState) _then) = __$ManageCsStateCopyWithImpl;
@override @useResult
$Res call({
 ManageCsStatus status, List<ManageCsUser> csUsers, List<CsUserSuggestion> suggestions, String query, int page, int pageSize, int totalItems, int totalPages, String errorMessage, ManageCsAction? action, ManageCsActionStatus actionStatus, String actionTarget, String actionError
});




}
/// @nodoc
class __$ManageCsStateCopyWithImpl<$Res>
    implements _$ManageCsStateCopyWith<$Res> {
  __$ManageCsStateCopyWithImpl(this._self, this._then);

  final _ManageCsState _self;
  final $Res Function(_ManageCsState) _then;

/// Create a copy of ManageCsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? csUsers = null,Object? suggestions = null,Object? query = null,Object? page = null,Object? pageSize = null,Object? totalItems = null,Object? totalPages = null,Object? errorMessage = null,Object? action = freezed,Object? actionStatus = null,Object? actionTarget = null,Object? actionError = null,}) {
  return _then(_ManageCsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ManageCsStatus,csUsers: null == csUsers ? _self._csUsers : csUsers // ignore: cast_nullable_to_non_nullable
as List<ManageCsUser>,suggestions: null == suggestions ? _self._suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<CsUserSuggestion>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,pageSize: null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,totalItems: null == totalItems ? _self.totalItems : totalItems // ignore: cast_nullable_to_non_nullable
as int,totalPages: null == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as int,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as ManageCsAction?,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as ManageCsActionStatus,actionTarget: null == actionTarget ? _self.actionTarget : actionTarget // ignore: cast_nullable_to_non_nullable
as String,actionError: null == actionError ? _self.actionError : actionError // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
