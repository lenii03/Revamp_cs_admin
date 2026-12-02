// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'approval_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ApprovalScreenEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApprovalScreenEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ApprovalScreenEvent()';
}


}

/// @nodoc
class $ApprovalScreenEventCopyWith<$Res>  {
$ApprovalScreenEventCopyWith(ApprovalScreenEvent _, $Res Function(ApprovalScreenEvent) __);
}


/// Adds pattern-matching-related methods to [ApprovalScreenEvent].
extension ApprovalScreenEventPatterns on ApprovalScreenEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( FetchApprovals value)?  fetchApprovals,TResult Function( LoadApprovalSuggestions value)?  loadSuggestions,TResult Function( ApplyApprovalFilters value)?  applyFilters,TResult Function( ChangeApprovalPage value)?  changePage,TResult Function( ChangeApprovalPageSize value)?  changePageSize,TResult Function( ApproveApproval value)?  approve,TResult Function( RejectApproval value)?  reject,required TResult orElse(),}){
final _that = this;
switch (_that) {
case FetchApprovals() when fetchApprovals != null:
return fetchApprovals(_that);case LoadApprovalSuggestions() when loadSuggestions != null:
return loadSuggestions(_that);case ApplyApprovalFilters() when applyFilters != null:
return applyFilters(_that);case ChangeApprovalPage() when changePage != null:
return changePage(_that);case ChangeApprovalPageSize() when changePageSize != null:
return changePageSize(_that);case ApproveApproval() when approve != null:
return approve(_that);case RejectApproval() when reject != null:
return reject(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( FetchApprovals value)  fetchApprovals,required TResult Function( LoadApprovalSuggestions value)  loadSuggestions,required TResult Function( ApplyApprovalFilters value)  applyFilters,required TResult Function( ChangeApprovalPage value)  changePage,required TResult Function( ChangeApprovalPageSize value)  changePageSize,required TResult Function( ApproveApproval value)  approve,required TResult Function( RejectApproval value)  reject,}){
final _that = this;
switch (_that) {
case FetchApprovals():
return fetchApprovals(_that);case LoadApprovalSuggestions():
return loadSuggestions(_that);case ApplyApprovalFilters():
return applyFilters(_that);case ChangeApprovalPage():
return changePage(_that);case ChangeApprovalPageSize():
return changePageSize(_that);case ApproveApproval():
return approve(_that);case RejectApproval():
return reject(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( FetchApprovals value)?  fetchApprovals,TResult? Function( LoadApprovalSuggestions value)?  loadSuggestions,TResult? Function( ApplyApprovalFilters value)?  applyFilters,TResult? Function( ChangeApprovalPage value)?  changePage,TResult? Function( ChangeApprovalPageSize value)?  changePageSize,TResult? Function( ApproveApproval value)?  approve,TResult? Function( RejectApproval value)?  reject,}){
final _that = this;
switch (_that) {
case FetchApprovals() when fetchApprovals != null:
return fetchApprovals(_that);case LoadApprovalSuggestions() when loadSuggestions != null:
return loadSuggestions(_that);case ApplyApprovalFilters() when applyFilters != null:
return applyFilters(_that);case ChangeApprovalPage() when changePage != null:
return changePage(_that);case ChangeApprovalPageSize() when changePageSize != null:
return changePageSize(_that);case ApproveApproval() when approve != null:
return approve(_that);case RejectApproval() when reject != null:
return reject(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( int? page,  int? pageSize,  bool silent)?  fetchApprovals,TResult Function()?  loadSuggestions,TResult Function( String? query,  int? actionType,  int? status)?  applyFilters,TResult Function( int page)?  changePage,TResult Function( int pageSize)?  changePageSize,TResult Function( ApprovalRequest request)?  approve,TResult Function( ApprovalRequest request)?  reject,required TResult orElse(),}) {final _that = this;
switch (_that) {
case FetchApprovals() when fetchApprovals != null:
return fetchApprovals(_that.page,_that.pageSize,_that.silent);case LoadApprovalSuggestions() when loadSuggestions != null:
return loadSuggestions();case ApplyApprovalFilters() when applyFilters != null:
return applyFilters(_that.query,_that.actionType,_that.status);case ChangeApprovalPage() when changePage != null:
return changePage(_that.page);case ChangeApprovalPageSize() when changePageSize != null:
return changePageSize(_that.pageSize);case ApproveApproval() when approve != null:
return approve(_that.request);case RejectApproval() when reject != null:
return reject(_that.request);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( int? page,  int? pageSize,  bool silent)  fetchApprovals,required TResult Function()  loadSuggestions,required TResult Function( String? query,  int? actionType,  int? status)  applyFilters,required TResult Function( int page)  changePage,required TResult Function( int pageSize)  changePageSize,required TResult Function( ApprovalRequest request)  approve,required TResult Function( ApprovalRequest request)  reject,}) {final _that = this;
switch (_that) {
case FetchApprovals():
return fetchApprovals(_that.page,_that.pageSize,_that.silent);case LoadApprovalSuggestions():
return loadSuggestions();case ApplyApprovalFilters():
return applyFilters(_that.query,_that.actionType,_that.status);case ChangeApprovalPage():
return changePage(_that.page);case ChangeApprovalPageSize():
return changePageSize(_that.pageSize);case ApproveApproval():
return approve(_that.request);case RejectApproval():
return reject(_that.request);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( int? page,  int? pageSize,  bool silent)?  fetchApprovals,TResult? Function()?  loadSuggestions,TResult? Function( String? query,  int? actionType,  int? status)?  applyFilters,TResult? Function( int page)?  changePage,TResult? Function( int pageSize)?  changePageSize,TResult? Function( ApprovalRequest request)?  approve,TResult? Function( ApprovalRequest request)?  reject,}) {final _that = this;
switch (_that) {
case FetchApprovals() when fetchApprovals != null:
return fetchApprovals(_that.page,_that.pageSize,_that.silent);case LoadApprovalSuggestions() when loadSuggestions != null:
return loadSuggestions();case ApplyApprovalFilters() when applyFilters != null:
return applyFilters(_that.query,_that.actionType,_that.status);case ChangeApprovalPage() when changePage != null:
return changePage(_that.page);case ChangeApprovalPageSize() when changePageSize != null:
return changePageSize(_that.pageSize);case ApproveApproval() when approve != null:
return approve(_that.request);case RejectApproval() when reject != null:
return reject(_that.request);case _:
  return null;

}
}

}

/// @nodoc


class FetchApprovals implements ApprovalScreenEvent {
  const FetchApprovals({this.page, this.pageSize, this.silent = false});
  

 final  int? page;
 final  int? pageSize;
@JsonKey() final  bool silent;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FetchApprovalsCopyWith<FetchApprovals> get copyWith => _$FetchApprovalsCopyWithImpl<FetchApprovals>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FetchApprovals&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize)&&(identical(other.silent, silent) || other.silent == silent));
}


@override
int get hashCode => Object.hash(runtimeType,page,pageSize,silent);

@override
String toString() {
  return 'ApprovalScreenEvent.fetchApprovals(page: $page, pageSize: $pageSize, silent: $silent)';
}


}

/// @nodoc
abstract mixin class $FetchApprovalsCopyWith<$Res> implements $ApprovalScreenEventCopyWith<$Res> {
  factory $FetchApprovalsCopyWith(FetchApprovals value, $Res Function(FetchApprovals) _then) = _$FetchApprovalsCopyWithImpl;
@useResult
$Res call({
 int? page, int? pageSize, bool silent
});




}
/// @nodoc
class _$FetchApprovalsCopyWithImpl<$Res>
    implements $FetchApprovalsCopyWith<$Res> {
  _$FetchApprovalsCopyWithImpl(this._self, this._then);

  final FetchApprovals _self;
  final $Res Function(FetchApprovals) _then;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? page = freezed,Object? pageSize = freezed,Object? silent = null,}) {
  return _then(FetchApprovals(
page: freezed == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int?,pageSize: freezed == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int?,silent: null == silent ? _self.silent : silent // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class LoadApprovalSuggestions implements ApprovalScreenEvent {
  const LoadApprovalSuggestions();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoadApprovalSuggestions);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ApprovalScreenEvent.loadSuggestions()';
}


}




/// @nodoc


class ApplyApprovalFilters implements ApprovalScreenEvent {
  const ApplyApprovalFilters({this.query, this.actionType, this.status});
  

 final  String? query;
 final  int? actionType;
 final  int? status;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApplyApprovalFiltersCopyWith<ApplyApprovalFilters> get copyWith => _$ApplyApprovalFiltersCopyWithImpl<ApplyApprovalFilters>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApplyApprovalFilters&&(identical(other.query, query) || other.query == query)&&(identical(other.actionType, actionType) || other.actionType == actionType)&&(identical(other.status, status) || other.status == status));
}


@override
int get hashCode => Object.hash(runtimeType,query,actionType,status);

@override
String toString() {
  return 'ApprovalScreenEvent.applyFilters(query: $query, actionType: $actionType, status: $status)';
}


}

/// @nodoc
abstract mixin class $ApplyApprovalFiltersCopyWith<$Res> implements $ApprovalScreenEventCopyWith<$Res> {
  factory $ApplyApprovalFiltersCopyWith(ApplyApprovalFilters value, $Res Function(ApplyApprovalFilters) _then) = _$ApplyApprovalFiltersCopyWithImpl;
@useResult
$Res call({
 String? query, int? actionType, int? status
});




}
/// @nodoc
class _$ApplyApprovalFiltersCopyWithImpl<$Res>
    implements $ApplyApprovalFiltersCopyWith<$Res> {
  _$ApplyApprovalFiltersCopyWithImpl(this._self, this._then);

  final ApplyApprovalFilters _self;
  final $Res Function(ApplyApprovalFilters) _then;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? query = freezed,Object? actionType = freezed,Object? status = freezed,}) {
  return _then(ApplyApprovalFilters(
query: freezed == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String?,actionType: freezed == actionType ? _self.actionType : actionType // ignore: cast_nullable_to_non_nullable
as int?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc


class ChangeApprovalPage implements ApprovalScreenEvent {
  const ChangeApprovalPage(this.page);
  

 final  int page;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChangeApprovalPageCopyWith<ChangeApprovalPage> get copyWith => _$ChangeApprovalPageCopyWithImpl<ChangeApprovalPage>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChangeApprovalPage&&(identical(other.page, page) || other.page == page));
}


@override
int get hashCode => Object.hash(runtimeType,page);

@override
String toString() {
  return 'ApprovalScreenEvent.changePage(page: $page)';
}


}

/// @nodoc
abstract mixin class $ChangeApprovalPageCopyWith<$Res> implements $ApprovalScreenEventCopyWith<$Res> {
  factory $ChangeApprovalPageCopyWith(ChangeApprovalPage value, $Res Function(ChangeApprovalPage) _then) = _$ChangeApprovalPageCopyWithImpl;
@useResult
$Res call({
 int page
});




}
/// @nodoc
class _$ChangeApprovalPageCopyWithImpl<$Res>
    implements $ChangeApprovalPageCopyWith<$Res> {
  _$ChangeApprovalPageCopyWithImpl(this._self, this._then);

  final ChangeApprovalPage _self;
  final $Res Function(ChangeApprovalPage) _then;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? page = null,}) {
  return _then(ChangeApprovalPage(
null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class ChangeApprovalPageSize implements ApprovalScreenEvent {
  const ChangeApprovalPageSize(this.pageSize);
  

 final  int pageSize;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChangeApprovalPageSizeCopyWith<ChangeApprovalPageSize> get copyWith => _$ChangeApprovalPageSizeCopyWithImpl<ChangeApprovalPageSize>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChangeApprovalPageSize&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize));
}


@override
int get hashCode => Object.hash(runtimeType,pageSize);

@override
String toString() {
  return 'ApprovalScreenEvent.changePageSize(pageSize: $pageSize)';
}


}

/// @nodoc
abstract mixin class $ChangeApprovalPageSizeCopyWith<$Res> implements $ApprovalScreenEventCopyWith<$Res> {
  factory $ChangeApprovalPageSizeCopyWith(ChangeApprovalPageSize value, $Res Function(ChangeApprovalPageSize) _then) = _$ChangeApprovalPageSizeCopyWithImpl;
@useResult
$Res call({
 int pageSize
});




}
/// @nodoc
class _$ChangeApprovalPageSizeCopyWithImpl<$Res>
    implements $ChangeApprovalPageSizeCopyWith<$Res> {
  _$ChangeApprovalPageSizeCopyWithImpl(this._self, this._then);

  final ChangeApprovalPageSize _self;
  final $Res Function(ChangeApprovalPageSize) _then;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pageSize = null,}) {
  return _then(ChangeApprovalPageSize(
null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class ApproveApproval implements ApprovalScreenEvent {
  const ApproveApproval(this.request);
  

 final  ApprovalRequest request;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApproveApprovalCopyWith<ApproveApproval> get copyWith => _$ApproveApprovalCopyWithImpl<ApproveApproval>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApproveApproval&&(identical(other.request, request) || other.request == request));
}


@override
int get hashCode => Object.hash(runtimeType,request);

@override
String toString() {
  return 'ApprovalScreenEvent.approve(request: $request)';
}


}

/// @nodoc
abstract mixin class $ApproveApprovalCopyWith<$Res> implements $ApprovalScreenEventCopyWith<$Res> {
  factory $ApproveApprovalCopyWith(ApproveApproval value, $Res Function(ApproveApproval) _then) = _$ApproveApprovalCopyWithImpl;
@useResult
$Res call({
 ApprovalRequest request
});




}
/// @nodoc
class _$ApproveApprovalCopyWithImpl<$Res>
    implements $ApproveApprovalCopyWith<$Res> {
  _$ApproveApprovalCopyWithImpl(this._self, this._then);

  final ApproveApproval _self;
  final $Res Function(ApproveApproval) _then;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? request = null,}) {
  return _then(ApproveApproval(
null == request ? _self.request : request // ignore: cast_nullable_to_non_nullable
as ApprovalRequest,
  ));
}


}

/// @nodoc


class RejectApproval implements ApprovalScreenEvent {
  const RejectApproval(this.request);
  

 final  ApprovalRequest request;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RejectApprovalCopyWith<RejectApproval> get copyWith => _$RejectApprovalCopyWithImpl<RejectApproval>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RejectApproval&&(identical(other.request, request) || other.request == request));
}


@override
int get hashCode => Object.hash(runtimeType,request);

@override
String toString() {
  return 'ApprovalScreenEvent.reject(request: $request)';
}


}

/// @nodoc
abstract mixin class $RejectApprovalCopyWith<$Res> implements $ApprovalScreenEventCopyWith<$Res> {
  factory $RejectApprovalCopyWith(RejectApproval value, $Res Function(RejectApproval) _then) = _$RejectApprovalCopyWithImpl;
@useResult
$Res call({
 ApprovalRequest request
});




}
/// @nodoc
class _$RejectApprovalCopyWithImpl<$Res>
    implements $RejectApprovalCopyWith<$Res> {
  _$RejectApprovalCopyWithImpl(this._self, this._then);

  final RejectApproval _self;
  final $Res Function(RejectApproval) _then;

/// Create a copy of ApprovalScreenEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? request = null,}) {
  return _then(RejectApproval(
null == request ? _self.request : request // ignore: cast_nullable_to_non_nullable
as ApprovalRequest,
  ));
}


}

// dart format on
