import 'package:freezed_annotation/freezed_annotation.dart';
import '../../domain/entities/online_user.dart';
import '../../domain/entities/online_user_params.dart';

part 'online_id_event.freezed.dart';

@freezed
abstract class OnlineIdEvent with _$OnlineIdEvent {
  const factory OnlineIdEvent.fetchOnlineIds({int? page, int? pageSize}) =
      FetchOnlineIds;

  const factory OnlineIdEvent.loadOnlineUserSuggestions() =
      LoadOnlineUserSuggestions;

  const factory OnlineIdEvent.searchOnlineIds(String query) = SearchOnlineIds;

  const factory OnlineIdEvent.changeOnlineIdPage(int page) = ChangeOnlineIdPage;

  const factory OnlineIdEvent.changeOnlineIdPageSize(int pageSize) =
      ChangeOnlineIdPageSize;

  const factory OnlineIdEvent.selectOnlineId(OnlineUser? selectedUser) =
      SelectOnlineId;

  const factory OnlineIdEvent.addOnlineId(SaveOnlineUserParams params) =
      AddOnlineId;

  const factory OnlineIdEvent.editOnlineId(SaveOnlineUserParams params) =
      EditOnlineId;

  const factory OnlineIdEvent.deleteOnlineId(OnlineUser user) = DeleteOnlineId;

  const factory OnlineIdEvent.linkOnlineIdAccounts(
    Map<String, dynamic> payload,
  ) = LinkOnlineIdAccounts;

  const factory OnlineIdEvent.updateOnlineIdStatus({
    required String loginId,
    required int status,
  }) = UpdateOnlineIdStatus;

  const factory OnlineIdEvent.sendOpeningAccountEmail(String loginId) =
      SendOpeningAccountEmail;

  const factory OnlineIdEvent.resetOnlineId({
    required String loginId,
    required String resetType,
  }) = ResetOnlineId;
}
