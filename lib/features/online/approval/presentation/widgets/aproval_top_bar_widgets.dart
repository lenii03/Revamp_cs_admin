import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../shared/widgets/app_palette.dart';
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
    final palette = AppPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showBackButton) ...[
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.arrow_back_rounded, color: palette.text),
                  tooltip: 'Back to Dashboard',
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Online  /  Approval Screen',
                    style: TextStyle(color: palette.subText, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'Approval',
                        style: TextStyle(
                          color: palette.text,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 12),
                      BlocBuilder<ApprovalScreenBloc, ApprovalScreenState>(
                        buildWhen: (previous, current) =>
                            previous.totalItems != current.totalItems ||
                            previous.status != current.status,
                        builder: (context, state) {
                          if (state.status != ApprovalStatus.success) {
                            return const SizedBox.shrink();
                          }
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.control,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${state.totalItems}',
                              style: TextStyle(
                                color: palette.subText,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Requests to add, edit or delete online accounts. '
                    'Double-click a request to approve or reject it.',
                    style: TextStyle(color: palette.subText, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              flex: 4,
              child: LayoutBuilder(
                builder: (context, constraints) => Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(
                      AppPalette.controlRadius,
                    ),
                    border: Border.all(color: palette.border),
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
                      hintStyle: TextStyle(
                        color: palette.subText,
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: palette.subText,
                        size: 19,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: _FilterDropdown(
                label: 'Action',
                options: _actionOptions,
                selector: (state) => state.actionFilter,
                onChanged: (value) =>
                    bloc.add(ApplyApprovalFilters(actionType: value)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: _FilterDropdown(
                label: 'Status',
                options: _statusOptions,
                selector: (state) => state.statusFilter,
                onChanged: (value) =>
                    bloc.add(ApplyApprovalFilters(status: value)),
              ),
            ),
            const Spacer(flex: 1),
          ],
        ),
      ],
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.options,
    required this.selector,
    required this.onChanged,
  });

  final String label;
  final Map<int, String> options;
  final int Function(ApprovalScreenState state) selector;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Container(
      height: 42,
      padding: const EdgeInsets.only(left: 14, right: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppPalette.controlRadius),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: palette.subText, fontSize: 13)),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: BlocSelector<ApprovalScreenBloc, ApprovalScreenState, int>(
                selector: selector,
                builder: (context, value) => DropdownButton<int>(
                  value: value,
                  isExpanded: true,
                  dropdownColor: palette.surface,
                  borderRadius: BorderRadius.circular(10),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: palette.subText,
                  ),
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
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
          ),
        ],
      ),
    );
  }
}
