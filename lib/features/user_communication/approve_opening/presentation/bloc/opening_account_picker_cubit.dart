import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/opening_account.dart';
import '../../domain/entities/opening_account_query.dart';
import '../../domain/usecases/approve_opening_usecases.dart';
import 'opening_account_picker_state.dart';

/// Lives as long as one Add Opening Account dialog.
class OpeningAccountPickerCubit extends Cubit<OpeningAccountPickerState> {
  OpeningAccountPickerCubit({
    required GetOpeningAccountsUseCase getAccounts,
    required GetOpeningAccountSuggestionsUseCase getSuggestions,
  }) : _getAccounts = getAccounts,
       _getSuggestions = getSuggestions,
       super(const OpeningAccountPickerState());

  final GetOpeningAccountsUseCase _getAccounts;
  final GetOpeningAccountSuggestionsUseCase _getSuggestions;
  int _latestLoad = 0;

  Future<void> loadSuggestions() async {
    final result = await _getSuggestions();
    if (isClosed) return;
    result.fold(
      (_) {},
      (suggestions) => emit(state.copyWith(suggestions: suggestions)),
    );
  }

  /// Retries what failed when the dialog opened, including the suggestions.
  Future<void> reload() => Future.wait<void>([
    load(),
    if (state.suggestions.isEmpty) loadSuggestions(),
  ]);

  Future<void> search(String query) {
    emit(state.copyWith(query: query.trim()));
    return load(page: 1);
  }

  Future<void> changePage(int page) async {
    if (page < 1 || page == state.page) return;
    if (state.totalPages > 0 && page > state.totalPages) return;
    await load(page: page);
  }

  Future<void> changePageSize(int pageSize) {
    final totalPages = (state.totalItems / pageSize).ceil();
    var page = state.page;
    if (page > totalPages) page = totalPages;
    if (page < 1) page = 1;
    return load(page: page, pageSize: pageSize);
  }

  void select(OpeningAccount? account) {
    emit(state.copyWith(selected: account));
  }

  Future<void> load({int? page, int? pageSize}) async {
    final targetPage = page ?? state.page;
    final targetSize = pageSize ?? state.pageSize;
    final loadId = ++_latestLoad;

    emit(state.copyWith(isLoading: true, errorMessage: ''));
    final result = await _getAccounts(
      OpeningAccountQuery.fromSearch(
        state.query,
        page: targetPage,
        size: targetSize,
      ),
    );
    if (isClosed || loadId != _latestLoad) return;

    result.fold(
      (error) => emit(
        state.copyWith(
          isLoading: false,
          errorMessage: error,
          items: const [],
          selected: null,
        ),
      ),
      (data) {
        if (data.items.isEmpty &&
            data.totalPages > 0 &&
            targetPage > data.totalPages) {
          load(page: data.totalPages, pageSize: targetSize);
          return;
        }
        emit(
          state.copyWith(
            isLoading: false,
            items: data.items,
            page: data.currentPage < 1 ? 1 : data.currentPage,
            pageSize: targetSize,
            totalItems: data.totalItems,
            totalPages: data.totalPages,
            selected: data.items.isEmpty ? null : data.items.first,
          ),
        );
      },
    );
  }
}
