import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/features/cs/manage_cs/presentation/bloc/manage_cs_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';
import '../../../../../core/authorization/app_permission.dart';
import '../../../../../shared/widgets/app_data_grid.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../../domain/entities/manage_cs_user.dart';
import '../bloc/manage_cs_bloc.dart';
import '../bloc/manage_cs_state.dart';
import 'manage_cs_reset_password_dialog.dart';
import 'manage_cs_user_form_dialog.dart';

class ManageCsTableWidget extends StatelessWidget {
  const ManageCsTableWidget({super.key});

  static const _permissionColumns = [
    (field: 'cs', title: 'CS', permission: AppPermission.createCsLogin),
    (
      field: 'online',
      title: 'Online',
      permission: AppPermission.createOnlineUser,
    ),
    (
      field: 'approve',
      title: 'Approve',
      permission: AppPermission.approveOnlineUser,
    ),
    (field: 'demo', title: 'Demo', permission: AppPermission.createDemoAccount),
    (field: 'csLogs', title: 'CS Logs', permission: AppPermission.viewCsLogs),
    (
      field: 'openingAccount',
      title: 'Opening Account',
      permission: AppPermission.approvalOpeningAccount,
    ),
    (field: 'reports', title: 'Reports', permission: AppPermission.viewReports),
    (
      field: 'sendDisclaimer',
      title: 'Send OLUser Disclaimer',
      permission: AppPermission.sendOlUserDisclaimer,
    ),
    (
      field: 'customerRatio',
      title: 'Customer Ratio',
      permission: AppPermission.viewCustomerRatio,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: double.infinity,
      decoration: palette.panel(),
      child: BlocBuilder<ManageCsBloc, ManageCsState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.csUsers != current.csUsers,
        builder: (context, state) {
          if (state.isLoading || state.status == ManageCsStatus.initial) {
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
                    onPressed: () =>
                        context.read<ManageCsBloc>().add(const FetchCsList()),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Reload'),
                  ),
                ],
              ),
            );
          }
          if (state.csUsers.isEmpty) {
            return Center(
              child: Text("No Data", style: TextStyle(color: palette.subText)),
            );
          }
          return _buildDataTable(context, state.csUsers);
        },
      ),
    );
  }

  Widget _buildDataTable(BuildContext context, List<ManageCsUser> dataList) {
    final palette = AppPalette.of(context);

    // Yes: a blue check in a soft square. No: a red cross.
    Widget flagRenderer(TrinaColumnRendererContext renderContext) {
      final yes = renderContext.cell.value == 'Y';
      return Center(
        child: yes
            ? Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 15,
                  color: palette.accent,
                  semanticLabel: 'Yes',
                ),
              )
            : Icon(
                Icons.close_rounded,
                size: 17,
                color: palette.error,
                semanticLabel: 'No',
              ),
      );
    }

    TrinaColumn textColumn(
      String title,
      String field,
      double width, {
      TrinaColumnFrozen frozen = TrinaColumnFrozen.none,
      TrinaColumnRenderer? renderer,
    }) {
      return TrinaColumn(
        frozen: frozen,
        title: title,
        field: field,
        type: TrinaColumnType.text(),
        readOnly: true,
        width: width,
        renderer: renderer,
      );
    }

    final List<TrinaColumn> columns = [
      textColumn('LoginId', 'loginId', 120, frozen: TrinaColumnFrozen.start),
      textColumn(
        'Employee Id',
        'employeeId',
        120,
        frozen: TrinaColumnFrozen.start,
      ),
      textColumn('Email', 'email', 220),
      textColumn('Active', 'isActive', 100, renderer: flagRenderer),
      for (final column in _permissionColumns)
        textColumn(
          column.title,
          column.field,
          column.title.length > 12 ? 190 : 110,
          renderer: flagRenderer,
        ),
      textColumn('Created', 'created', 180),
      textColumn('Last Modified', 'lastModified', 180),
      textColumn('Last Login', 'lastLogin', 180),
      textColumn('Created By', 'createdBy', 130),
      textColumn('Modified By', 'modifiedBy', 130),
      TrinaColumn(
        title: '',
        field: 'action',
        type: TrinaColumnType.text(),
        width: 60,
        readOnly: true,
        frozen: TrinaColumnFrozen.end,
        enableSorting: false,
        enableContextMenu: false,
        enableDropToResize: false,
        enableColumnDrag: false,
        enableEditingMode: false,
        renderer: (rendererContext) {
          final loginId =
              rendererContext.row.cells['loginId']?.value.toString() ?? '';
          final user = dataList
              .where((item) => item.loginId == loginId)
              .firstOrNull;
          return PopupMenuButton<String>(
            tooltip: 'Actions',
            icon: Icon(Icons.more_vert_rounded, color: palette.subText),
            color: palette.surface,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: palette.border),
            ),
            enabled: user != null,
            onSelected: (String result) {
              if (user == null) return;
              switch (result) {
                case 'Edit':
                  WLog.click(LogId.btnCsEdit);
                  showManageCsUserFormDialog(context, user: user);
                case 'Delete':
                  WLog.click(LogId.btnCsDelete);
                  _confirmDelete(context, user);
                case 'Reset':
                  WLog.click(LogId.btnCsResetPassword);
                  showManageCsResetPasswordDialog(context, user);
              }
            },
            itemBuilder: (BuildContext context) {
              PopupMenuItem<String> item(
                String value,
                String label,
                IconData icon, {
                bool destructive = false,
              }) {
                final color = destructive ? palette.error : palette.text;
                return PopupMenuItem<String>(
                  value: value,
                  height: 40,
                  child: Row(
                    children: [
                      Icon(icon, size: 17, color: color),
                      const SizedBox(width: 10),
                      Text(
                        label,
                        style: TextStyle(color: color, fontSize: 13),
                      ),
                    ],
                  ),
                );
              }

              return <PopupMenuEntry<String>>[
                item('Edit', 'Edit', Icons.edit_outlined),
                item(
                  'Delete',
                  'Delete',
                  Icons.delete_outline_rounded,
                  destructive: true,
                ),
                item('Reset', 'Reset Password', Icons.lock_reset_rounded),
              ];
            },
          );
        },
      ),
    ];

    String check(bool value) => value ? 'Y' : 'N';
    String orDash(String value) => value.trim().isEmpty ? '-' : value;

    final List<TrinaRow> rows = dataList.map((csUser) {
      return TrinaRow(
        cells: {
          'loginId': TrinaCell(value: csUser.loginId),
          'employeeId': TrinaCell(value: csUser.employeeId),
          'email': TrinaCell(value: csUser.email),
          'isActive': TrinaCell(value: check(csUser.isActive)),
          for (final column in _permissionColumns)
            column.field: TrinaCell(
              value: check(csUser.hasPermissionBit(column.permission.bit)),
            ),
          'created': TrinaCell(value: orDash(csUser.created)),
          'lastModified': TrinaCell(value: orDash(csUser.lastModified)),
          'lastLogin': TrinaCell(value: orDash(csUser.lastLogin)),
          'createdBy': TrinaCell(value: csUser.createdBy),
          'modifiedBy': TrinaCell(value: csUser.modifiedBy),
          'action': TrinaCell(value: ''),
        },
      );
    }).toList();

    return AppDataGrid(
      key: ValueKey(dataList),
      columns: columns,
      rows: rows,
      enableHeaderTools: false,
      selectingMode: TrinaGridSelectingMode.row,
      activatedColor: palette.accent.withValues(
        alpha: palette.isDark ? 0.24 : 0.16,
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, ManageCsUser user) async {
    final bloc = context.read<ManageCsBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmationDialog(
        title: 'Delete Customer Service Account',
        message:
            'Are you sure want to delete customer service account ${user.loginId}?',
        confirmLabel: 'Confirm',
        isDestructive: true,
      ),
    );
    if (confirmed ?? false) bloc.add(DeleteCsUser(user.loginId));
  }
}
