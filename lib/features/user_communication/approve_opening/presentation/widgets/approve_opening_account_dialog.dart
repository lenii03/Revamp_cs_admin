import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../injector.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../../../../../shared/widgets/app_pagination_bar.dart';
import '../../../../../shared/widgets/app_suggestion_field.dart';
import '../../domain/entities/opening_account_suggestion.dart';
import '../bloc/approve_opening_bloc.dart';
import '../bloc/approve_opening_event.dart';
import '../bloc/opening_account_picker_cubit.dart';
import '../bloc/opening_account_picker_state.dart';
import 'opening_account_grid.dart';

Future<void> showAddOpeningAccountDialog(BuildContext context) {
  final bloc = context.read<ApproveOpeningBloc>();
  return showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: LogId.mdiOpeningAddAccount),
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: bloc),
        BlocProvider(
          create: (_) => locator<OpeningAccountPickerCubit>()
            ..load()
            ..loadSuggestions(),
        ),
      ],
      child: const AddOpeningAccountDialog(),
    ),
  );
}

/// Stays open after Add so several accounts can be picked, like the old app.
class AddOpeningAccountDialog extends StatelessWidget {
  const AddOpeningAccountDialog({super.key});

  void _add(BuildContext context) {
    final bloc = context.read<ApproveOpeningBloc>();
    final selected = context.read<OpeningAccountPickerCubit>().state.selected;

    void warn(String message) => showDialog<void>(
      context: context,
      builder: (_) => AppNoticeDialog(
        title: 'Warning',
        message: message,
        type: AppNoticeType.warning,
      ),
    );

    if (selected == null) return warn('Please select a Login Id first!');
    if (bloc.state.isStaged(selected)) {
      return warn('Selected Login Id and Account Id exist!');
    }
    bloc.add(AddToStaging(selected));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${selected.loginId} - ${selected.custId} added'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OpeningAccountPickerCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBgColor = isDark
        ? AppColors.systemGroupedBackgroundDark
        : AppColors.white;
    final textColor = isDark ? Colors.white : AppColors.black;
    final hintColor = isDark ? Colors.white54 : Colors.black54;
    final separatorColor = isDark
        ? AppColors.separatorDark
        : AppColors.lighterGrey;

    return Dialog(
      backgroundColor: dialogBgColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 900,
        height: 640,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Add Opening Account',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close,
                    color: AppColors.destructiveRedDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) => Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: separatorColor),
                ),
                child: AppSuggestionField<OpeningAccountSuggestion>(
                  autofocus: true,
                  optionsMaxWidth: constraints.maxWidth,
                  options: (query) => cubit.state.suggestions
                      .where((item) => item.matches(query))
                      .take(50),
                  optionLabel: (option) => option.label,
                  onSelected: (option) => cubit.search(option.label),
                  onChanged: (value) {
                    if (value.trim().isEmpty && cubit.state.query.isNotEmpty) {
                      cubit.search('');
                    }
                  },
                  onSubmitted: cubit.search,
                  decoration: InputDecoration(
                    hintText: 'Search Account ID',
                    hintStyle: TextStyle(color: hintColor),
                    suffixIcon: Icon(Icons.search, color: hintColor),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: separatorColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                    BlocBuilder<
                      OpeningAccountPickerCubit,
                      OpeningAccountPickerState
                    >(
                      buildWhen: (previous, current) =>
                          previous.isLoading != current.isLoading ||
                          previous.errorMessage != current.errorMessage ||
                          previous.items != current.items,
                      builder: (context, state) =>
                          _table(context, state, textColor, hintColor),
                    ),
              ),
            ),
            BlocBuilder<OpeningAccountPickerCubit, OpeningAccountPickerState>(
              builder: (context, state) => AppPaginationBar(
                page: state.page,
                pageSize: state.pageSize,
                totalItems: state.totalItems,
                totalPages: state.totalPages,
                enabled: !state.isLoading,
                onPageChanged: cubit.changePage,
                onPageSizeChanged: cubit.changePageSize,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: WLog.logged(LogId.btnOpeningDialogClose, () => Navigator.pop(context)),
                  child: Text('Close', style: TextStyle(color: hintColor)),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: WLog.logged(
                    LogId.btnOpeningDialogAdd,
                    () => _add(context),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                  ),
                  child: const Text(
                    'Add',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _table(
    BuildContext context,
    OpeningAccountPickerState state,
    Color textColor,
    Color hintColor,
  ) {
    final cubit = context.read<OpeningAccountPickerCubit>();
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      );
    }
    if (state.errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              state.errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.destructiveRedDark),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: cubit.reload,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reload'),
            ),
          ],
        ),
      );
    }
    if (state.items.isEmpty) {
      return Center(
        child: Text(
          'No opening account data found',
          style: TextStyle(color: hintColor),
        ),
      );
    }
    return OpeningAccountGrid(
      accounts: state.items,
      highlightFirstRow: true,
      onSelected: cubit.select,
    );
  }
}
