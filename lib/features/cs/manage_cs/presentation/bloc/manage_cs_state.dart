import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/cs_user_suggestion.dart';
import '../../domain/entities/manage_cs_user.dart';

part 'manage_cs_state.freezed.dart';

enum ManageCsStatus { initial, loading, success, failure }

enum ManageCsAction { add, edit, delete, resetPassword }

enum ManageCsActionStatus { idle, inProgress, success, failure }

@freezed
abstract class ManageCsState with _$ManageCsState {
  const factory ManageCsState({
    @Default(ManageCsStatus.initial) ManageCsStatus status,
    @Default(<ManageCsUser>[]) List<ManageCsUser> csUsers,
    @Default(<CsUserSuggestion>[]) List<CsUserSuggestion> suggestions,
    @Default('') String query,
    @Default(1) int page,
    @Default(30) int pageSize,
    @Default(0) int totalItems,
    @Default(0) int totalPages,
    @Default('') String errorMessage,
    ManageCsAction? action,
    @Default(ManageCsActionStatus.idle) ManageCsActionStatus actionStatus,
    @Default('') String actionTarget,
    @Default('') String actionError,
  }) = _ManageCsState;

  const ManageCsState._();

  bool get isLoading => status == ManageCsStatus.loading;
  bool get hasError => status == ManageCsStatus.failure;
  bool get isActionInProgress =>
      actionStatus == ManageCsActionStatus.inProgress;
  bool get canGoPrevious => page > 1;
  bool get canGoNext => page < totalPages;

  int get firstEntry => totalItems == 0 ? 0 : (page - 1) * pageSize + 1;
  int get lastEntry {
    final end = page * pageSize;
    return end > totalItems ? totalItems : end;
  }
}
