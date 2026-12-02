import 'package:el_csadmin/features/online/approval/domain/entities/approval_request.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_bloc.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_event.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_state.dart';
import 'package:el_csadmin/features/online/approval/presentation/widgets/approval_detail_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';

import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/app_date_formatter.dart';
import '../../../../../shared/widgets/app_data_grid.dart';

class ApprovalTableWidget extends StatelessWidget {
  const ApprovalTableWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.appContainerBackground;
    final separatorColor = isDark
        ? AppColors.separatorDark
        : AppColors.separatorLight;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: separatorColor),
      ),
      child: BlocBuilder<ApprovalScreenBloc, ApprovalScreenState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.items != current.items,
        builder: (context, state) {
          if (state.isLoading || state.status == ApprovalStatus.initial) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryColor),
            );
          }
          if (state.hasError) {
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
                    onPressed: () => context.read<ApprovalScreenBloc>().add(
                      const FetchApprovals(),
                    ),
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
                'No user data found.',
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).extension<ThemeColors>()?.unselectedLabel,
                ),
              ),
            );
          }
          return _buildTable(context, state.items);
        },
      ),
    );
  }

  Widget _buildTable(BuildContext context, List<ApprovalRequest> items) {
    final itemsById = {for (final item in items) item.approvalId: item};
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget actionRenderer(TrinaColumnRendererContext renderContext) {
      final action = renderContext.cell.value.toString();
      final color = switch (action) {
        'Add' => isDark ? Colors.greenAccent : const Color(0xFF4CAF50),
        'Edit' => isDark ? Colors.orangeAccent : const Color(0xFFFF9800),
        'Delete' => isDark ? Colors.redAccent : const Color(0xFFF44336),
        _ => Colors.grey,
      };
      return Text(
        action,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      );
    }

    Widget statusRenderer(TrinaColumnRendererContext renderContext) {
      final status = renderContext.cell.value.toString();
      final color = switch (status) {
        'Approved' => const Color(0xFF4CAF50),
        'Rejected' => const Color(0xFFF44336),
        'Pending' => const Color(0xFFC08080),
        _ => Colors.grey.shade600,
      };
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            status,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }

    TrinaColumn column(
      String title,
      String field,
      double width, {
      TrinaColumnFrozen frozen = TrinaColumnFrozen.none,
      TrinaColumnRenderer? renderer,
    }) => TrinaColumn(
      title: title,
      field: field,
      type: TrinaColumnType.text(),
      width: width,
      minWidth: width,
      frozen: frozen,
      renderer: renderer,
      readOnly: true,
    );

    final columns = [
      column(
        'Action',
        'action',
        80,
        frozen: TrinaColumnFrozen.start,
        renderer: actionRenderer,
      ),
      column('Login Id', 'loginId', 100, frozen: TrinaColumnFrozen.start),
      column('Email', 'email', 200),
      column('Login Type', 'loginType', 150),
      column('Status', 'status', 116, renderer: statusRenderer),
      column('Account Expired', 'accountExpired', 140),
      column('Sales / Branch Id', 'salesOrBranch', 130),
      column('Created By', 'createdBy', 100),
      column('Permissions', 'permissions', 100),
      column('Approval Id', 'approvalId', 100),
    ];

    final rows = items.map((item) {
      return TrinaRow(
        cells: {
          'action': TrinaCell(value: item.actionLabel),
          'loginId': TrinaCell(value: item.loginId),
          'email': TrinaCell(value: item.email),
          'loginType': TrinaCell(value: item.loginTypeLabel),
          'status': TrinaCell(value: item.statusLabel),
          'accountExpired': TrinaCell(
            value: item.isNeverExpired
                ? 'Never Expired'
                : AppDateFormatter.toDayMonthYear(item.accountExpired),
          ),
          'salesOrBranch': TrinaCell(value: item.salesId),
          'createdBy': TrinaCell(value: item.createdBy),
          'permissions': TrinaCell(value: item.permissions.toString()),
          'approvalId': TrinaCell(value: item.approvalId.toString()),
        },
      );
    }).toList();

    return AppDataGrid(
      key: ValueKey(items),
      columns: columns,
      rows: rows,
      autoSizeMode: TrinaAutoSizeMode.scale,
      hideUnneededScrollbars: true,
      onRowDoubleTap: (row) {
        // Resolve by ApprovalId: the row index changes when a column is sorted.
        final id = int.tryParse(
          row.cells['approvalId']?.value?.toString() ?? '',
        );
        final item = itemsById[id];
        if (item != null) showApprovalDetailDialog(context, item);
      },
    );
  }
}
