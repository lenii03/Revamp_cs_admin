import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/approval_query.dart';
import '../../domain/entities/approval_request.dart';
import '../../domain/entities/approval_suggestion.dart';

part 'approval_state.freezed.dart';

enum ApprovalStatus { initial, loading, success, failure }

enum ApprovalAction { approve, reject }

enum ApprovalActionStatus { idle, inProgress, success, failure }

@freezed
abstract class ApprovalScreenState with _$ApprovalScreenState {
  const factory ApprovalScreenState({
    @Default(ApprovalStatus.initial) ApprovalStatus status,
    @Default(<ApprovalRequest>[]) List<ApprovalRequest> items,
    @Default(<ApprovalSuggestion>[]) List<ApprovalSuggestion> suggestions,
    @Default('') String query,
    @Default(ApprovalQuery.showAll) int actionFilter,
    @Default(ApprovalQuery.showAll) int statusFilter,
    @Default(1) int page,
    @Default(30) int pageSize,
    @Default(0) int totalItems,
    @Default(0) int totalPages,
    @Default('') String errorMessage,

    ApprovalAction? action,
    @Default(ApprovalActionStatus.idle) ApprovalActionStatus actionStatus,
    @Default('') String actionTarget,
    @Default('') String actionMessage,

    /// The decision was saved but the list could not be reloaded.
    @Default(false) bool refreshFailed,
  }) = _ApprovalScreenState;

  const ApprovalScreenState._();

  bool get isLoading => status == ApprovalStatus.loading;
  bool get hasError => status == ApprovalStatus.failure;
  bool get isActionInProgress =>
      actionStatus == ApprovalActionStatus.inProgress;
}
