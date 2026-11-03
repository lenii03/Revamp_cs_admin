import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/opening_account.dart';

part 'approve_opening_state.freezed.dart';

@freezed
abstract class ApproveOpeningState with _$ApproveOpeningState {
  const factory ApproveOpeningState({
    @Default(<OpeningAccount>[]) List<OpeningAccount> staged,
    OpeningAccount? selected,
    @Default(false) bool isSending,

    /// Set when a send finishes; [noticeId] announces each new result.
    @Default('') String notice,
    @Default(false) bool noticeIsError,
    @Default(0) int noticeId,
  }) = _ApproveOpeningState;

  const ApproveOpeningState._();

  bool isStaged(OpeningAccount account) =>
      staged.any((item) => item.isSameAccount(account));
}
