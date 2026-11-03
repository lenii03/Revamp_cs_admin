import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/opening_account.dart';
import '../../domain/entities/opening_account_suggestion.dart';

part 'opening_account_picker_state.freezed.dart';

@freezed
abstract class OpeningAccountPickerState with _$OpeningAccountPickerState {
  const factory OpeningAccountPickerState({
    @Default(true) bool isLoading,
    @Default('') String errorMessage,
    @Default(<OpeningAccount>[]) List<OpeningAccount> items,
    @Default(<OpeningAccountSuggestion>[])
    List<OpeningAccountSuggestion> suggestions,
    @Default('') String query,
    @Default(1) int page,
    @Default(30) int pageSize,
    @Default(0) int totalItems,
    @Default(0) int totalPages,

    /// Like the old app, the first row is selected after each load.
    OpeningAccount? selected,
  }) = _OpeningAccountPickerState;
}
