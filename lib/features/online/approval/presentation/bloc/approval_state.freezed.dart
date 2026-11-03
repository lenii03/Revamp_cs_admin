// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'approval_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ApprovalScreenState {

 ApprovalStatus get status; List<ApprovalRequest> get items; List<ApprovalSuggestion> get suggestions; String get query; int get actionFilter; int get statusFilter; int get page; int get pageSize; int get totalItems; int get totalPages; String get errorMessage; ApprovalAction? get action; ApprovalActionStatus get actionStatus; String get actionTarget; String get actionMessage;/// The decision was saved but the list could not be reloaded.
 bool get refreshFailed;
/// Create a copy of ApprovalScreenState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApprovalScreenStateCopyWith<ApprovalScreenState> get copyWith => _$ApprovalScreenStateCopyWithImpl<ApprovalScreenState>(this as ApprovalScreenState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApprovalScreenState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.items, items)&&const DeepCollectionEquality().equals(other.suggestions, suggestions)&&(identical(other.query, query) || other.query == query)&&(identical(other.actionFilter, actionFilter) || other.actionFilter == actionFilter)&&(identical(other.statusFilter, statusFilter) || other.statusFilter == statusFilter)&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize)&&(identical(other.totalItems, totalItems) || other.totalItems == totalItems)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.action, action) || other.action == action)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionTarget, actionTarget) || other.actionTarget == actionTarget)&&(identical(other.actionMessage, actionMessage) || other.actionMessage == actionMessage)&&(identical(other.refreshFailed, refreshFailed) || other.refreshFailed == refreshFailed));
}


@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(items),const DeepCollectionEquality().hash(suggestions),query,actionFilter,statusFilter,page,pageSize,totalItems,totalPages,errorMessage,action,actionStatus,actionTarget,actionMessage,refreshFailed);

@override
String toString() {
  return 'ApprovalScreenState(status: $status, items: $items, suggestions: $suggestions, query: $query, actionFilter: $actionFilter, statusFilter: $statusFilter, page: $page, pageSize: $pageSize, totalItems: $totalItems, totalPages: $totalPages, errorMessage: $errorMessage, action: $action, actionStatus: $actionStatus, actionTarget: $actionTarget, actionMessage: $actionMessage, refreshFailed: $refreshFailed)';
}


}

/// @nodoc
abstract mixin class $ApprovalScreenStateCopyWith<$Res>  {
  factory $ApprovalScreenStateCopyWith(ApprovalScreenState value, $Res Function(ApprovalScreenState) _then) = _$ApprovalScreenStateCopyWithImpl;
@useResult
$Res call({
 ApprovalStatus status, List<ApprovalRequest> items, List<ApprovalSuggestion> suggestions, String query, int actionFilter, int statusFilter, int page, int pageSize, int totalItems, int totalPages, String errorMessage, ApprovalAction? action, ApprovalActionStatus actionStatus, String actionTarget, String actionMessage, bool refreshFailed
});




}
/// @nodoc
class _$ApprovalScreenStateCopyWithImpl<$Res>
    implements $ApprovalScreenStateCopyWith<$Res> {
  _$ApprovalScreenStateCopyWithImpl(this._self, this._then);

  final ApprovalScreenState _self;
  final $Res Function(ApprovalScreenState) _then;

/// Create a copy of ApprovalScreenState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? items = null,Object? suggestions = null,Object? query = null,Object? actionFilter = null,Object? statusFilter = null,Object? page = null,Object? pageSize = null,Object? totalItems = null,Object? totalPages = null,Object? errorMessage = null,Object? action = freezed,Object? actionStatus = null,Object? actionTarget = null,Object? actionMessage = null,Object? refreshFailed = null,}) {
  return _then(ApprovalScreenState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<ApprovalRequest>,suggestions: null == suggestions ? _self.suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<ApprovalSuggestion>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,actionFilter: null == actionFilter ? _self.actionFilter : actionFilter // ignore: cast_nullable_to_non_nullable
as int,statusFilter: null == statusFilter ? _self.statusFilter : statusFilter // ignore: cast_nullable_to_non_nullable
as int,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,pageSize: null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,totalItems: null == totalItems ? _self.totalItems : totalItems // ignore: cast_nullable_to_non_nullable
as int,totalPages: null == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as int,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as ApprovalAction?,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as ApprovalActionStatus,actionTarget: null == actionTarget ? _self.actionTarget : actionTarget // ignore: cast_nullable_to_non_nullable
as String,actionMessage: null == actionMessage ? _self.actionMessage : actionMessage // ignore: cast_nullable_to_non_nullable
as String,refreshFailed: null == refreshFailed ? _self.refreshFailed : refreshFailed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ApprovalScreenState].
extension ApprovalScreenStatePatterns on ApprovalScreenState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ApprovalScreenState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ApprovalScreenState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ApprovalScreenState value)  $default,){
final _that = this;
switch (_that) {
case _ApprovalScreenState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ApprovalScreenState value)?  $default,){
final _that = this;
switch (_that) {
case _ApprovalScreenState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ApprovalStatus status,  List<ApprovalRequest> items,  List<ApprovalSuggestion> suggestions,  String query,  int actionFilter,  int statusFilter,  int page,  int pageSize,  int totalItems,  int totalPages,  String errorMessage,  ApprovalAction? action,  ApprovalActionStatus actionStatus,  String actionTarget,  String actionMessage,  bool refreshFailed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ApprovalScreenState() when $default != null:
return $default(_that.status,_that.items,_that.suggestions,_that.query,_that.actionFilter,_that.statusFilter,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionMessage,_that.refreshFailed);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ApprovalStatus status,  List<ApprovalRequest> items,  List<ApprovalSuggestion> suggestions,  String query,  int actionFilter,  int statusFilter,  int page,  int pageSize,  int totalItems,  int totalPages,  String errorMessage,  ApprovalAction? action,  ApprovalActionStatus actionStatus,  String actionTarget,  String actionMessage,  bool refreshFailed)  $default,) {final _that = this;
switch (_that) {
case _ApprovalScreenState():
return $default(_that.status,_that.items,_that.suggestions,_that.query,_that.actionFilter,_that.statusFilter,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionMessage,_that.refreshFailed);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ApprovalStatus status,  List<ApprovalRequest> items,  List<ApprovalSuggestion> suggestions,  String query,  int actionFilter,  int statusFilter,  int page,  int pageSize,  int totalItems,  int totalPages,  String errorMessage,  ApprovalAction? action,  ApprovalActionStatus actionStatus,  String actionTarget,  String actionMessage,  bool refreshFailed)?  $default,) {final _that = this;
switch (_that) {
case _ApprovalScreenState() when $default != null:
return $default(_that.status,_that.items,_that.suggestions,_that.query,_that.actionFilter,_that.statusFilter,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.errorMessage,_that.action,_that.actionStatus,_that.actionTarget,_that.actionMessage,_that.refreshFailed);case _:
  return null;

}
}

}

/// @nodoc


class _ApprovalScreenState extends ApprovalScreenState {
  const _ApprovalScreenState({this.status = ApprovalStatus.initial,  List<ApprovalRequest> items = const <ApprovalRequest>[],  List<ApprovalSuggestion> suggestions = const <ApprovalSuggestion>[], this.query = '', this.actionFilter = ApprovalQuery.showAll, this.statusFilter = ApprovalQuery.showAll, this.page = 1, this.pageSize = 30, this.totalItems = 0, this.totalPages = 0, this.errorMessage = '', this.action, this.actionStatus = ApprovalActionStatus.idle, this.actionTarget = '', this.actionMessage = '', this.refreshFailed = false}): _items = items,_suggestions = suggestions,super._();
  

@override@JsonKey() final  ApprovalStatus status;
 final  List<ApprovalRequest> _items;
@override@JsonKey() List<ApprovalRequest> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

 final  List<ApprovalSuggestion> _suggestions;
@override@JsonKey() List<ApprovalSuggestion> get suggestions {
  if (_suggestions is EqualUnmodifiableListView) return _suggestions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_suggestions);
}

@override@JsonKey() final  String query;
@override@JsonKey() final  int actionFilter;
@override@JsonKey() final  int statusFilter;
@override@JsonKey() final  int page;
@override@JsonKey() final  int pageSize;
@override@JsonKey() final  int totalItems;
@override@JsonKey() final  int totalPages;
@override@JsonKey() final  String errorMessage;
@override final  ApprovalAction? action;
@override@JsonKey() final  ApprovalActionStatus actionStatus;
@override@JsonKey() final  String actionTarget;
@override@JsonKey() final  String actionMessage;
/// The decision was saved but the list could not be reloaded.
@override@JsonKey() final  bool refreshFailed;

/// Create a copy of ApprovalScreenState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ApprovalScreenStateCopyWith<_ApprovalScreenState> get copyWith => __$ApprovalScreenStateCopyWithImpl<_ApprovalScreenState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ApprovalScreenState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other._items, _items)&&const DeepCollectionEquality().equals(other._suggestions, _suggestions)&&(identical(other.query, query) || other.query == query)&&(identical(other.actionFilter, actionFilter) || other.actionFilter == actionFilter)&&(identical(other.statusFilter, statusFilter) || other.statusFilter == statusFilter)&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize)&&(identical(other.totalItems, totalItems) || other.totalItems == totalItems)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.action, action) || other.action == action)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionTarget, actionTarget) || other.actionTarget == actionTarget)&&(identical(other.actionMessage, actionMessage) || other.actionMessage == actionMessage)&&(identical(other.refreshFailed, refreshFailed) || other.refreshFailed == refreshFailed));
}


@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(_items),const DeepCollectionEquality().hash(_suggestions),query,actionFilter,statusFilter,page,pageSize,totalItems,totalPages,errorMessage,action,actionStatus,actionTarget,actionMessage,refreshFailed);

@override
String toString() {
  return 'ApprovalScreenState(status: $status, items: $items, suggestions: $suggestions, query: $query, actionFilter: $actionFilter, statusFilter: $statusFilter, page: $page, pageSize: $pageSize, totalItems: $totalItems, totalPages: $totalPages, errorMessage: $errorMessage, action: $action, actionStatus: $actionStatus, actionTarget: $actionTarget, actionMessage: $actionMessage, refreshFailed: $refreshFailed)';
}


}

/// @nodoc
abstract mixin class _$ApprovalScreenStateCopyWith<$Res> implements $ApprovalScreenStateCopyWith<$Res> {
  factory _$ApprovalScreenStateCopyWith(_ApprovalScreenState value, $Res Function(_ApprovalScreenState) _then) = __$ApprovalScreenStateCopyWithImpl;
@override @useResult
$Res call({
 ApprovalStatus status, List<ApprovalRequest> items, List<ApprovalSuggestion> suggestions, String query, int actionFilter, int statusFilter, int page, int pageSize, int totalItems, int totalPages, String errorMessage, ApprovalAction? action, ApprovalActionStatus actionStatus, String actionTarget, String actionMessage, bool refreshFailed
});




}
/// @nodoc
class __$ApprovalScreenStateCopyWithImpl<$Res>
    implements _$ApprovalScreenStateCopyWith<$Res> {
  __$ApprovalScreenStateCopyWithImpl(this._self, this._then);

  final _ApprovalScreenState _self;
  final $Res Function(_ApprovalScreenState) _then;

/// Create a copy of ApprovalScreenState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? items = null,Object? suggestions = null,Object? query = null,Object? actionFilter = null,Object? statusFilter = null,Object? page = null,Object? pageSize = null,Object? totalItems = null,Object? totalPages = null,Object? errorMessage = null,Object? action = freezed,Object? actionStatus = null,Object? actionTarget = null,Object? actionMessage = null,Object? refreshFailed = null,}) {
  return _then(_ApprovalScreenState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<ApprovalRequest>,suggestions: null == suggestions ? _self._suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<ApprovalSuggestion>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,actionFilter: null == actionFilter ? _self.actionFilter : actionFilter // ignore: cast_nullable_to_non_nullable
as int,statusFilter: null == statusFilter ? _self.statusFilter : statusFilter // ignore: cast_nullable_to_non_nullable
as int,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,pageSize: null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,totalItems: null == totalItems ? _self.totalItems : totalItems // ignore: cast_nullable_to_non_nullable
as int,totalPages: null == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as int,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as ApprovalAction?,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as ApprovalActionStatus,actionTarget: null == actionTarget ? _self.actionTarget : actionTarget // ignore: cast_nullable_to_non_nullable
as String,actionMessage: null == actionMessage ? _self.actionMessage : actionMessage // ignore: cast_nullable_to_non_nullable
as String,refreshFailed: null == refreshFailed ? _self.refreshFailed : refreshFailed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
