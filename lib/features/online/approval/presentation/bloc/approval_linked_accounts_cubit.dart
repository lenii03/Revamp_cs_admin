import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/approval_usecases.dart';
import 'approval_linked_accounts_state.dart';

/// Lives as long as one detail dialog; each table reloads on its own.
class ApprovalLinkedAccountsCubit extends Cubit<ApprovalLinkedAccountsState> {
  ApprovalLinkedAccountsCubit({
    required GetApprovalLinkedAccountsUseCase getLinkedAccounts,
    required GetApprovalNewLinkedAccountsUseCase getNewLinkedAccounts,
  }) : _getLinkedAccounts = getLinkedAccounts,
       _getNewLinkedAccounts = getNewLinkedAccounts,
       super(const ApprovalLinkedAccountsState());

  final GetApprovalLinkedAccountsUseCase _getLinkedAccounts;
  final GetApprovalNewLinkedAccountsUseCase _getNewLinkedAccounts;

  Future<void> loadLinked(String loginId) async {
    emit(state.copyWith(isLinkedLoading: true, linkedError: ''));
    final result = await _getLinkedAccounts(loginId);
    if (isClosed) return;
    result.fold(
      (error) => emit(
        state.copyWith(
          isLinkedLoading: false,
          linkedError: error,
          linked: const [],
        ),
      ),
      (items) => emit(state.copyWith(isLinkedLoading: false, linked: items)),
    );
  }

  Future<void> loadNewLinked(int approvalId) async {
    emit(state.copyWith(isNewLinkedLoading: true, newLinkedError: ''));
    final result = await _getNewLinkedAccounts(approvalId);
    if (isClosed) return;
    result.fold(
      (error) => emit(
        state.copyWith(
          isNewLinkedLoading: false,
          newLinkedError: error,
          newLinked: const [],
        ),
      ),
      (items) =>
          emit(state.copyWith(isNewLinkedLoading: false, newLinked: items)),
    );
  }
}
