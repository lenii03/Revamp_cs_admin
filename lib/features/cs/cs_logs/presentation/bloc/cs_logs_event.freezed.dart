// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cs_logs_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CsLogsEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CsLogsEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'CsLogsEvent()';
}


}

/// @nodoc
class $CsLogsEventCopyWith<$Res>  {
$CsLogsEventCopyWith(CsLogsEvent _, $Res Function(CsLogsEvent) __);
}


/// Adds pattern-matching-related methods to [CsLogsEvent].
extension CsLogsEventPatterns on CsLogsEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( FetchCsLogsEvent value)?  fetchCsLogs,TResult Function( SearchCsLogs value)?  searchCsLogs,TResult Function( LoadCsLoginSuggestions value)?  loadCsLoginSuggestions,TResult Function( ChangeCsLogsPage value)?  changeCsLogsPage,TResult Function( ChangeCsLogsPageSize value)?  changeCsLogsPageSize,required TResult orElse(),}){
final _that = this;
switch (_that) {
case FetchCsLogsEvent() when fetchCsLogs != null:
return fetchCsLogs(_that);case SearchCsLogs() when searchCsLogs != null:
return searchCsLogs(_that);case LoadCsLoginSuggestions() when loadCsLoginSuggestions != null:
return loadCsLoginSuggestions(_that);case ChangeCsLogsPage() when changeCsLogsPage != null:
return changeCsLogsPage(_that);case ChangeCsLogsPageSize() when changeCsLogsPageSize != null:
return changeCsLogsPageSize(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( FetchCsLogsEvent value)  fetchCsLogs,required TResult Function( SearchCsLogs value)  searchCsLogs,required TResult Function( LoadCsLoginSuggestions value)  loadCsLoginSuggestions,required TResult Function( ChangeCsLogsPage value)  changeCsLogsPage,required TResult Function( ChangeCsLogsPageSize value)  changeCsLogsPageSize,}){
final _that = this;
switch (_that) {
case FetchCsLogsEvent():
return fetchCsLogs(_that);case SearchCsLogs():
return searchCsLogs(_that);case LoadCsLoginSuggestions():
return loadCsLoginSuggestions(_that);case ChangeCsLogsPage():
return changeCsLogsPage(_that);case ChangeCsLogsPageSize():
return changeCsLogsPageSize(_that);case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( FetchCsLogsEvent value)?  fetchCsLogs,TResult? Function( SearchCsLogs value)?  searchCsLogs,TResult? Function( LoadCsLoginSuggestions value)?  loadCsLoginSuggestions,TResult? Function( ChangeCsLogsPage value)?  changeCsLogsPage,TResult? Function( ChangeCsLogsPageSize value)?  changeCsLogsPageSize,}){
final _that = this;
switch (_that) {
case FetchCsLogsEvent() when fetchCsLogs != null:
return fetchCsLogs(_that);case SearchCsLogs() when searchCsLogs != null:
return searchCsLogs(_that);case LoadCsLoginSuggestions() when loadCsLoginSuggestions != null:
return loadCsLoginSuggestions(_that);case ChangeCsLogsPage() when changeCsLogsPage != null:
return changeCsLogsPage(_that);case ChangeCsLogsPageSize() when changeCsLogsPageSize != null:
return changeCsLogsPageSize(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( int? page,  int? pageSize)?  fetchCsLogs,TResult Function( CsLogFilter filter)?  searchCsLogs,TResult Function()?  loadCsLoginSuggestions,TResult Function( int page)?  changeCsLogsPage,TResult Function( int pageSize)?  changeCsLogsPageSize,required TResult orElse(),}) {final _that = this;
switch (_that) {
case FetchCsLogsEvent() when fetchCsLogs != null:
return fetchCsLogs(_that.page,_that.pageSize);case SearchCsLogs() when searchCsLogs != null:
return searchCsLogs(_that.filter);case LoadCsLoginSuggestions() when loadCsLoginSuggestions != null:
return loadCsLoginSuggestions();case ChangeCsLogsPage() when changeCsLogsPage != null:
return changeCsLogsPage(_that.page);case ChangeCsLogsPageSize() when changeCsLogsPageSize != null:
return changeCsLogsPageSize(_that.pageSize);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( int? page,  int? pageSize)  fetchCsLogs,required TResult Function( CsLogFilter filter)  searchCsLogs,required TResult Function()  loadCsLoginSuggestions,required TResult Function( int page)  changeCsLogsPage,required TResult Function( int pageSize)  changeCsLogsPageSize,}) {final _that = this;
switch (_that) {
case FetchCsLogsEvent():
return fetchCsLogs(_that.page,_that.pageSize);case SearchCsLogs():
return searchCsLogs(_that.filter);case LoadCsLoginSuggestions():
return loadCsLoginSuggestions();case ChangeCsLogsPage():
return changeCsLogsPage(_that.page);case ChangeCsLogsPageSize():
return changeCsLogsPageSize(_that.pageSize);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( int? page,  int? pageSize)?  fetchCsLogs,TResult? Function( CsLogFilter filter)?  searchCsLogs,TResult? Function()?  loadCsLoginSuggestions,TResult? Function( int page)?  changeCsLogsPage,TResult? Function( int pageSize)?  changeCsLogsPageSize,}) {final _that = this;
switch (_that) {
case FetchCsLogsEvent() when fetchCsLogs != null:
return fetchCsLogs(_that.page,_that.pageSize);case SearchCsLogs() when searchCsLogs != null:
return searchCsLogs(_that.filter);case LoadCsLoginSuggestions() when loadCsLoginSuggestions != null:
return loadCsLoginSuggestions();case ChangeCsLogsPage() when changeCsLogsPage != null:
return changeCsLogsPage(_that.page);case ChangeCsLogsPageSize() when changeCsLogsPageSize != null:
return changeCsLogsPageSize(_that.pageSize);case _:
  return null;

}
}

}

/// @nodoc


class FetchCsLogsEvent implements CsLogsEvent {
  const FetchCsLogsEvent({this.page, this.pageSize});
  

 final  int? page;
 final  int? pageSize;

/// Create a copy of CsLogsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FetchCsLogsEventCopyWith<FetchCsLogsEvent> get copyWith => _$FetchCsLogsEventCopyWithImpl<FetchCsLogsEvent>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FetchCsLogsEvent&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize));
}


@override
int get hashCode => Object.hash(runtimeType,page,pageSize);

@override
String toString() {
  return 'CsLogsEvent.fetchCsLogs(page: $page, pageSize: $pageSize)';
}


}

/// @nodoc
abstract mixin class $FetchCsLogsEventCopyWith<$Res> implements $CsLogsEventCopyWith<$Res> {
  factory $FetchCsLogsEventCopyWith(FetchCsLogsEvent value, $Res Function(FetchCsLogsEvent) _then) = _$FetchCsLogsEventCopyWithImpl;
@useResult
$Res call({
 int? page, int? pageSize
});




}
/// @nodoc
class _$FetchCsLogsEventCopyWithImpl<$Res>
    implements $FetchCsLogsEventCopyWith<$Res> {
  _$FetchCsLogsEventCopyWithImpl(this._self, this._then);

  final FetchCsLogsEvent _self;
  final $Res Function(FetchCsLogsEvent) _then;

/// Create a copy of CsLogsEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? page = freezed,Object? pageSize = freezed,}) {
  return _then(FetchCsLogsEvent(
page: freezed == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int?,pageSize: freezed == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc


class SearchCsLogs implements CsLogsEvent {
  const SearchCsLogs(this.filter);
  

 final  CsLogFilter filter;

/// Create a copy of CsLogsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SearchCsLogsCopyWith<SearchCsLogs> get copyWith => _$SearchCsLogsCopyWithImpl<SearchCsLogs>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SearchCsLogs&&(identical(other.filter, filter) || other.filter == filter));
}


@override
int get hashCode => Object.hash(runtimeType,filter);

@override
String toString() {
  return 'CsLogsEvent.searchCsLogs(filter: $filter)';
}


}

/// @nodoc
abstract mixin class $SearchCsLogsCopyWith<$Res> implements $CsLogsEventCopyWith<$Res> {
  factory $SearchCsLogsCopyWith(SearchCsLogs value, $Res Function(SearchCsLogs) _then) = _$SearchCsLogsCopyWithImpl;
@useResult
$Res call({
 CsLogFilter filter
});




}
/// @nodoc
class _$SearchCsLogsCopyWithImpl<$Res>
    implements $SearchCsLogsCopyWith<$Res> {
  _$SearchCsLogsCopyWithImpl(this._self, this._then);

  final SearchCsLogs _self;
  final $Res Function(SearchCsLogs) _then;

/// Create a copy of CsLogsEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? filter = null,}) {
  return _then(SearchCsLogs(
null == filter ? _self.filter : filter // ignore: cast_nullable_to_non_nullable
as CsLogFilter,
  ));
}


}

/// @nodoc


class LoadCsLoginSuggestions implements CsLogsEvent {
  const LoadCsLoginSuggestions();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoadCsLoginSuggestions);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'CsLogsEvent.loadCsLoginSuggestions()';
}


}




/// @nodoc


class ChangeCsLogsPage implements CsLogsEvent {
  const ChangeCsLogsPage(this.page);
  

 final  int page;

/// Create a copy of CsLogsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChangeCsLogsPageCopyWith<ChangeCsLogsPage> get copyWith => _$ChangeCsLogsPageCopyWithImpl<ChangeCsLogsPage>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChangeCsLogsPage&&(identical(other.page, page) || other.page == page));
}


@override
int get hashCode => Object.hash(runtimeType,page);

@override
String toString() {
  return 'CsLogsEvent.changeCsLogsPage(page: $page)';
}


}

/// @nodoc
abstract mixin class $ChangeCsLogsPageCopyWith<$Res> implements $CsLogsEventCopyWith<$Res> {
  factory $ChangeCsLogsPageCopyWith(ChangeCsLogsPage value, $Res Function(ChangeCsLogsPage) _then) = _$ChangeCsLogsPageCopyWithImpl;
@useResult
$Res call({
 int page
});




}
/// @nodoc
class _$ChangeCsLogsPageCopyWithImpl<$Res>
    implements $ChangeCsLogsPageCopyWith<$Res> {
  _$ChangeCsLogsPageCopyWithImpl(this._self, this._then);

  final ChangeCsLogsPage _self;
  final $Res Function(ChangeCsLogsPage) _then;

/// Create a copy of CsLogsEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? page = null,}) {
  return _then(ChangeCsLogsPage(
null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class ChangeCsLogsPageSize implements CsLogsEvent {
  const ChangeCsLogsPageSize(this.pageSize);
  

 final  int pageSize;

/// Create a copy of CsLogsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChangeCsLogsPageSizeCopyWith<ChangeCsLogsPageSize> get copyWith => _$ChangeCsLogsPageSizeCopyWithImpl<ChangeCsLogsPageSize>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChangeCsLogsPageSize&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize));
}


@override
int get hashCode => Object.hash(runtimeType,pageSize);

@override
String toString() {
  return 'CsLogsEvent.changeCsLogsPageSize(pageSize: $pageSize)';
}


}

/// @nodoc
abstract mixin class $ChangeCsLogsPageSizeCopyWith<$Res> implements $CsLogsEventCopyWith<$Res> {
  factory $ChangeCsLogsPageSizeCopyWith(ChangeCsLogsPageSize value, $Res Function(ChangeCsLogsPageSize) _then) = _$ChangeCsLogsPageSizeCopyWithImpl;
@useResult
$Res call({
 int pageSize
});




}
/// @nodoc
class _$ChangeCsLogsPageSizeCopyWithImpl<$Res>
    implements $ChangeCsLogsPageSizeCopyWith<$Res> {
  _$ChangeCsLogsPageSizeCopyWithImpl(this._self, this._then);

  final ChangeCsLogsPageSize _self;
  final $Res Function(ChangeCsLogsPageSize) _then;

/// Create a copy of CsLogsEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pageSize = null,}) {
  return _then(ChangeCsLogsPageSize(
null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
