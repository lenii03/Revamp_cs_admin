import 'package:el_csadmin/features/online/approval/domain/entities/approval_request.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_bloc.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_event.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_state.dart';
import 'package:el_csadmin/features/online/approval/presentation/widgets/approval_detail_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';

import '../../../../../core/utils/app_date_formatter.dart';
import '../../../../../shared/widgets/app_data_grid.dart';
import '../../../../../shared/widgets/app_palette.dart';

class ApprovalTableWidget extends StatelessWidget {
  const ApprovalTableWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Container(
      width: double.infinity,
      decoration: palette.panel(),
      child: BlocBuilder<ApprovalScreenBloc, ApprovalScreenState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.items != current.items,
        builder: (context, state) {
          if (state.isLoading || state.status == ApprovalStatus.initial) {
            return Center(
              child: CircularProgressIndicator(
                color: palette.accent,
                strokeWidth: 2.5,
              ),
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
                    style: TextStyle(color: palette.error),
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
                style: TextStyle(color: palette.subText),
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
    final palette = AppPalette.of(context);

    // The request type as an icon and plain text: Add +, Edit pencil and
    // Delete a red bin.
    Widget actionRenderer(TrinaColumnRendererContext renderContext) {
      final action = renderContext.cell.value.toString();
      final (icon, color) = switch (action) {
        'Add' => (Icons.add_rounded, palette.success),
        'Edit' => (Icons.edit_outlined, palette.warning),
        'Delete' => (Icons.delete_outline_rounded, palette.error),
        _ => (Icons.help_outline_rounded, palette.muted),
      };
      return Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              action,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.text,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      );
    }

    // A soft pill with a dot: Approved green, Rejected red, Pending amber.
    Widget statusRenderer(TrinaColumnRendererContext renderContext) {
      final status = renderContext.cell.value.toString();
      final color = switch (status) {
        'Approved' => palette.success,
        'Rejected' => palette.error,
        'Pending' => palette.warning,
        _ => palette.muted,
      };
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: palette.isDark ? 0.14 : 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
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
      activatedColor: palette.accent.withValues(
        alpha: palette.isDark ? 0.24 : 0.16,
      ),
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
