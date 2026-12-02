import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/manage_cs_params.dart';

part 'manage_cs_event.freezed.dart';

@freezed
abstract class ManageCsEvent with _$ManageCsEvent {
  const factory ManageCsEvent.fetchCsList({int? page, int? pageSize}) =
      FetchCsList;

  const factory ManageCsEvent.loadCsSuggestions() = LoadCsSuggestions;

  const factory ManageCsEvent.searchCsUser(String query) = SearchCsUser;

  const factory ManageCsEvent.changeCsPage(int page) = ChangeCsPage;

  const factory ManageCsEvent.changeCsPageSize(int pageSize) = ChangeCsPageSize;

  const factory ManageCsEvent.addCsUser(CreateCsUserParams params) = AddCsUser;

  const factory ManageCsEvent.editCsUser(UpdateCsUserParams params) =
      EditCsUser;

  const factory ManageCsEvent.deleteCsUser(String loginId) = DeleteCsUser;

  const factory ManageCsEvent.resetPasswordCsUser(
    ResetCsPasswordParams params,
  ) = ResetPasswordCsUser;
}
