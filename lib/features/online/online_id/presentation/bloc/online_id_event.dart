import 'package:freezed_annotation/freezed_annotation.dart';
import '../../domain/entities/online_user.dart';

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

  const factory OnlineIdEvent.addOnlineId(Map<String, dynamic> data) =
      AddOnlineId;

  const factory OnlineIdEvent.editOnlineId(Map<String, dynamic> data) =
      EditOnlineId;

  const factory OnlineIdEvent.deleteOnlineId(String loginId) = DeleteOnlineId;

  const factory OnlineIdEvent.resetOnlineId({
    required String loginId,
    required String resetType,
  }) = ResetOnlineId;
}
