import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/opening_account.dart';

part 'approve_opening_event.freezed.dart';

@freezed
sealed class ApproveOpeningEvent with _$ApproveOpeningEvent {
  const factory ApproveOpeningEvent.addToStaging(OpeningAccount account) =
      AddToStaging;
  const factory ApproveOpeningEvent.removeSelected() = RemoveSelectedAccount;
  const factory ApproveOpeningEvent.clearStaging() = ClearStaging;
  const factory ApproveOpeningEvent.selectAccount(OpeningAccount? account) =
      SelectStagedAccount;
  const factory ApproveOpeningEvent.sendSelected() = SendEmailToSelected;
  const factory ApproveOpeningEvent.sendToAll() = SendEmailToAll;
}
