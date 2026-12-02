import 'package:freezed_annotation/freezed_annotation.dart';
import '../../domain/entities/online_user.dart';
import '../../domain/entities/online_user_suggestion.dart';

part 'online_id_state.freezed.dart';

enum OnlineIdStatus { initial, loading, success, failure }

enum OnlineIdAction {
  add,
  edit,
  delete,
  updateStatus,
  sendEmail,
  link,
  resetPassword,
  resetPin,
}

enum OnlineIdActionStatus { idle, inProgress, success, failure }

@freezed
abstract class OnlineIdState with _$OnlineIdState {
  const factory OnlineIdState({
    @Default(OnlineIdStatus.initial) OnlineIdStatus status,
    @Default(<OnlineUser>[]) List<OnlineUser> users,
    @Default(<OnlineUserSuggestion>[]) List<OnlineUserSuggestion> suggestions,
    @Default('') String query,
    @Default(1) int page,
    @Default(30) int pageSize,
    @Default(0) int totalItems,
    @Default(0) int totalPages,
    OnlineUser? selectedUser,
    @Default('') String errorMessage,

    OnlineIdAction? action,
    @Default(OnlineIdActionStatus.idle) OnlineIdActionStatus actionStatus,
    @Default('') String actionTarget,

    /// The error after a failed action, or the server message after a reset.
    @Default('') String actionMessage,
  }) = _OnlineIdState;

  const OnlineIdState._();

  bool get isLoading => status == OnlineIdStatus.loading;
  bool get hasError => status == OnlineIdStatus.failure;
  bool get isActionInProgress =>
      actionStatus == OnlineIdActionStatus.inProgress;
}
