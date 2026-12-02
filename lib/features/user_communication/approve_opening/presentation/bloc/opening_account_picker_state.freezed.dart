// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'opening_account_picker_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$OpeningAccountPickerState {

 bool get isLoading; String get errorMessage; List<OpeningAccount> get items; List<OpeningAccountSuggestion> get suggestions; String get query; int get page; int get pageSize; int get totalItems; int get totalPages;/// Like the old app, the first row is selected after each load.
 OpeningAccount? get selected;
/// Create a copy of OpeningAccountPickerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpeningAccountPickerStateCopyWith<OpeningAccountPickerState> get copyWith => _$OpeningAccountPickerStateCopyWithImpl<OpeningAccountPickerState>(this as OpeningAccountPickerState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpeningAccountPickerState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&const DeepCollectionEquality().equals(other.items, items)&&const DeepCollectionEquality().equals(other.suggestions, suggestions)&&(identical(other.query, query) || other.query == query)&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize)&&(identical(other.totalItems, totalItems) || other.totalItems == totalItems)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.selected, selected) || other.selected == selected));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,errorMessage,const DeepCollectionEquality().hash(items),const DeepCollectionEquality().hash(suggestions),query,page,pageSize,totalItems,totalPages,selected);

@override
String toString() {
  return 'OpeningAccountPickerState(isLoading: $isLoading, errorMessage: $errorMessage, items: $items, suggestions: $suggestions, query: $query, page: $page, pageSize: $pageSize, totalItems: $totalItems, totalPages: $totalPages, selected: $selected)';
}


}

/// @nodoc
abstract mixin class $OpeningAccountPickerStateCopyWith<$Res>  {
  factory $OpeningAccountPickerStateCopyWith(OpeningAccountPickerState value, $Res Function(OpeningAccountPickerState) _then) = _$OpeningAccountPickerStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, String errorMessage, List<OpeningAccount> items, List<OpeningAccountSuggestion> suggestions, String query, int page, int pageSize, int totalItems, int totalPages, OpeningAccount? selected
});




}
/// @nodoc
class _$OpeningAccountPickerStateCopyWithImpl<$Res>
    implements $OpeningAccountPickerStateCopyWith<$Res> {
  _$OpeningAccountPickerStateCopyWithImpl(this._self, this._then);

  final OpeningAccountPickerState _self;
  final $Res Function(OpeningAccountPickerState) _then;

/// Create a copy of OpeningAccountPickerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? errorMessage = null,Object? items = null,Object? suggestions = null,Object? query = null,Object? page = null,Object? pageSize = null,Object? totalItems = null,Object? totalPages = null,Object? selected = freezed,}) {
  return _then(OpeningAccountPickerState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<OpeningAccount>,suggestions: null == suggestions ? _self.suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<OpeningAccountSuggestion>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,pageSize: null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,totalItems: null == totalItems ? _self.totalItems : totalItems // ignore: cast_nullable_to_non_nullable
as int,totalPages: null == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as int,selected: freezed == selected ? _self.selected : selected // ignore: cast_nullable_to_non_nullable
as OpeningAccount?,
  ));
}

}


/// Adds pattern-matching-related methods to [OpeningAccountPickerState].
extension OpeningAccountPickerStatePatterns on OpeningAccountPickerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpeningAccountPickerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpeningAccountPickerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpeningAccountPickerState value)  $default,){
final _that = this;
switch (_that) {
case _OpeningAccountPickerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpeningAccountPickerState value)?  $default,){
final _that = this;
switch (_that) {
case _OpeningAccountPickerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  String errorMessage,  List<OpeningAccount> items,  List<OpeningAccountSuggestion> suggestions,  String query,  int page,  int pageSize,  int totalItems,  int totalPages,  OpeningAccount? selected)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpeningAccountPickerState() when $default != null:
return $default(_that.isLoading,_that.errorMessage,_that.items,_that.suggestions,_that.query,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.selected);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  String errorMessage,  List<OpeningAccount> items,  List<OpeningAccountSuggestion> suggestions,  String query,  int page,  int pageSize,  int totalItems,  int totalPages,  OpeningAccount? selected)  $default,) {final _that = this;
switch (_that) {
case _OpeningAccountPickerState():
return $default(_that.isLoading,_that.errorMessage,_that.items,_that.suggestions,_that.query,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.selected);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  String errorMessage,  List<OpeningAccount> items,  List<OpeningAccountSuggestion> suggestions,  String query,  int page,  int pageSize,  int totalItems,  int totalPages,  OpeningAccount? selected)?  $default,) {final _that = this;
switch (_that) {
case _OpeningAccountPickerState() when $default != null:
return $default(_that.isLoading,_that.errorMessage,_that.items,_that.suggestions,_that.query,_that.page,_that.pageSize,_that.totalItems,_that.totalPages,_that.selected);case _:
  return null;

}
}

}

/// @nodoc


class _OpeningAccountPickerState implements OpeningAccountPickerState {
  const _OpeningAccountPickerState({this.isLoading = true, this.errorMessage = '',  List<OpeningAccount> items = const <OpeningAccount>[],  List<OpeningAccountSuggestion> suggestions = const <OpeningAccountSuggestion>[], this.query = '', this.page = 1, this.pageSize = 30, this.totalItems = 0, this.totalPages = 0, this.selected}): _items = items,_suggestions = suggestions;
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  String errorMessage;
 final  List<OpeningAccount> _items;
@override@JsonKey() List<OpeningAccount> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

 final  List<OpeningAccountSuggestion> _suggestions;
@override@JsonKey() List<OpeningAccountSuggestion> get suggestions {
  if (_suggestions is EqualUnmodifiableListView) return _suggestions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_suggestions);
}

@override@JsonKey() final  String query;
@override@JsonKey() final  int page;
@override@JsonKey() final  int pageSize;
@override@JsonKey() final  int totalItems;
@override@JsonKey() final  int totalPages;
/// Like the old app, the first row is selected after each load.
@override final  OpeningAccount? selected;

/// Create a copy of OpeningAccountPickerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpeningAccountPickerStateCopyWith<_OpeningAccountPickerState> get copyWith => __$OpeningAccountPickerStateCopyWithImpl<_OpeningAccountPickerState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpeningAccountPickerState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&const DeepCollectionEquality().equals(other._items, _items)&&const DeepCollectionEquality().equals(other._suggestions, _suggestions)&&(identical(other.query, query) || other.query == query)&&(identical(other.page, page) || other.page == page)&&(identical(other.pageSize, pageSize) || other.pageSize == pageSize)&&(identical(other.totalItems, totalItems) || other.totalItems == totalItems)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.selected, selected) || other.selected == selected));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,errorMessage,const DeepCollectionEquality().hash(_items),const DeepCollectionEquality().hash(_suggestions),query,page,pageSize,totalItems,totalPages,selected);

@override
String toString() {
  return 'OpeningAccountPickerState(isLoading: $isLoading, errorMessage: $errorMessage, items: $items, suggestions: $suggestions, query: $query, page: $page, pageSize: $pageSize, totalItems: $totalItems, totalPages: $totalPages, selected: $selected)';
}


}

/// @nodoc
abstract mixin class _$OpeningAccountPickerStateCopyWith<$Res> implements $OpeningAccountPickerStateCopyWith<$Res> {
  factory _$OpeningAccountPickerStateCopyWith(_OpeningAccountPickerState value, $Res Function(_OpeningAccountPickerState) _then) = __$OpeningAccountPickerStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, String errorMessage, List<OpeningAccount> items, List<OpeningAccountSuggestion> suggestions, String query, int page, int pageSize, int totalItems, int totalPages, OpeningAccount? selected
});




}
/// @nodoc
class __$OpeningAccountPickerStateCopyWithImpl<$Res>
    implements _$OpeningAccountPickerStateCopyWith<$Res> {
  __$OpeningAccountPickerStateCopyWithImpl(this._self, this._then);

  final _OpeningAccountPickerState _self;
  final $Res Function(_OpeningAccountPickerState) _then;

/// Create a copy of OpeningAccountPickerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? errorMessage = null,Object? items = null,Object? suggestions = null,Object? query = null,Object? page = null,Object? pageSize = null,Object? totalItems = null,Object? totalPages = null,Object? selected = freezed,}) {
  return _then(_OpeningAccountPickerState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<OpeningAccount>,suggestions: null == suggestions ? _self._suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<OpeningAccountSuggestion>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,pageSize: null == pageSize ? _self.pageSize : pageSize // ignore: cast_nullable_to_non_nullable
as int,totalItems: null == totalItems ? _self.totalItems : totalItems // ignore: cast_nullable_to_non_nullable
as int,totalPages: null == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as int,selected: freezed == selected ? _self.selected : selected // ignore: cast_nullable_to_non_nullable
as OpeningAccount?,
  ));
}


}

// dart format on
