import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/approval_linked_account.dart';

part 'approval_linked_accounts_state.freezed.dart';

@freezed
abstract class ApprovalLinkedAccountsState with _$ApprovalLinkedAccountsState {
  const factory ApprovalLinkedAccountsState({
    @Default(true) bool isLinkedLoading,
    @Default('') String linkedError,
    @Default(<ApprovalLinkedAccount>[]) List<ApprovalLinkedAccount> linked,
    @Default(true) bool isNewLinkedLoading,
    @Default('') String newLinkedError,
    @Default(<ApprovalNewLinkedAccount>[])
    List<ApprovalNewLinkedAccount> newLinked,
  }) = _ApprovalLinkedAccountsState;
}
