import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/approval_request.dart';

part 'approval_event.freezed.dart';

@freezed
sealed class ApprovalScreenEvent with _$ApprovalScreenEvent {
  /// [silent] keeps the current list visible while reloading.
  const factory ApprovalScreenEvent.fetchApprovals({
    int? page,
    int? pageSize,
    @Default(false) bool silent,
  }) = FetchApprovals;
  const factory ApprovalScreenEvent.loadSuggestions() = LoadApprovalSuggestions;

  /// Null keeps the current value of that filter.
  const factory ApprovalScreenEvent.applyFilters({
    String? query,
    int? actionType,
    int? status,
  }) = ApplyApprovalFilters;
  const factory ApprovalScreenEvent.changePage(int page) = ChangeApprovalPage;
  const factory ApprovalScreenEvent.changePageSize(int pageSize) =
      ChangeApprovalPageSize;
  const factory ApprovalScreenEvent.approve(ApprovalRequest request) =
      ApproveApproval;
  const factory ApprovalScreenEvent.reject(ApprovalRequest request) =
      RejectApproval;
}
