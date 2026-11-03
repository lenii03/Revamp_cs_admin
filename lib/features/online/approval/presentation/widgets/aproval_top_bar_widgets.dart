import 'package:el_csadmin/core/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../shared/widgets/app_suggestion_field.dart';
import '../../domain/entities/approval_query.dart';
import '../../domain/entities/approval_suggestion.dart';
import '../bloc/approval_bloc.dart';
import '../bloc/approval_event.dart';
import '../bloc/approval_state.dart';

const _actionOptions = <int, String>{
  ApprovalQuery.showAll: 'Show All',
  1: 'Add',
  2: 'Edit',
  3: 'Delete',
};

const _statusOptions = <int, String>{
  ApprovalQuery.showAll: 'Show All',
  0: 'Rejected',
  1: 'Pending',
  2: 'Approved',
};

class ApprovalTopBarWidget extends StatelessWidget {
  final bool showBackButton;

  const ApprovalTopBarWidget({super.key, this.showBackButton = false});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ApprovalScreenBloc>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.appContainerBackground;
    final separatorColor = isDark
        ? AppColors.separatorDark
        : AppColors.separatorLight;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final hintColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.unselectedLabel;

    return Row(
      children: [
        if (showBackButton) ...[
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back, color: textColor),
            tooltip: 'Back to Dashboard',
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          flex: 4,
          child: LayoutBuilder(
            builder: (context, constraints) => Container(
              height: 40,
              decoration: BoxDecoration(
                color: containerColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: separatorColor),
              ),
              child: AppSuggestionField<ApprovalSuggestion>(
                fontSize: 13,
                optionsMaxWidth: constraints.maxWidth,
                options: (query) => bloc.state.suggestions
                    .where((item) => item.matches(query))
                    .take(50),
                optionLabel: (option) => option.label,
                onSelected: (option) =>
                    bloc.add(ApplyApprovalFilters(query: option.label)),
                onChanged: (value) {
                  if (value.trim().isEmpty && bloc.state.query.isNotEmpty) {
                    bloc.add(const ApplyApprovalFilters(query: ''));
                  }
                },
                onSubmitted: (value) =>
                    bloc.add(ApplyApprovalFilters(query: value)),
                decoration: InputDecoration(
                  hintText: 'Search...',
                  hintStyle: TextStyle(color: hintColor),
                  prefixIcon: Icon(Icons.search, color: hintColor, size: 18),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Text('Action', style: TextStyle(color: hintColor, fontSize: 13)),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: _FilterDropdown(
            options: _actionOptions,
            selector: (state) => state.actionFilter,
            onChanged: (value) =>
                bloc.add(ApplyApprovalFilters(actionType: value)),
          ),
        ),
        const SizedBox(width: 16),
        Text('Status', style: TextStyle(color: hintColor, fontSize: 13)),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: _FilterDropdown(
            options: _statusOptions,
            selector: (state) => state.statusFilter,
            onChanged: (value) => bloc.add(ApplyApprovalFilters(status: value)),
          ),
        ),
        const Spacer(flex: 1),
      ],
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.options,
    required this.selector,
    required this.onChanged,
  });

  final Map<int, String> options;
  final int Function(ApprovalScreenState state) selector;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.appContainerBackground;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.separatorDark : AppColors.separatorLight,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: BlocSelector<ApprovalScreenBloc, ApprovalScreenState, int>(
          selector: selector,
          builder: (context, value) => DropdownButton<int>(
            value: value,
            isExpanded: true,
            dropdownColor: bgColor,
            icon: Icon(Icons.arrow_drop_down, color: textColor),
            style: TextStyle(color: textColor, fontSize: 13),
            onChanged: (newValue) {
              if (newValue != null) onChanged(newValue);
            },
            items: [
              for (final option in options.entries)
                DropdownMenuItem<int>(
                  value: option.key,
                  child: Text(option.value),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
