import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/features/cs/manage_cs/presentation/bloc/manage_cs_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';
import '../../../../../core/authorization/app_permission.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../shared/widgets/app_data_grid.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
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
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).extension<ThemeColors>()?.appContainerBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.separatorDark
              : AppColors.separatorLight,
        ),
      ),
      child: BlocBuilder<ManageCsBloc, ManageCsState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.csUsers != current.csUsers,
        builder: (context, state) {
          if (state.isLoading || state.status == ManageCsStatus.initial) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryDark),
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
            return const Center(
              child: Text(
                "No Data",
                style: TextStyle(color: AppColors.secondaryTextColorDark),
              ),
            );
          }
          return _buildDataTable(context, state.csUsers);
        },
      ),
    );
  }

  Widget _buildDataTable(BuildContext context, List<ManageCsUser> dataList) {
    TrinaColumn textColumn(
      String title,
      String field,
      double width, {
      TrinaColumnFrozen frozen = TrinaColumnFrozen.none,
    }) {
      return TrinaColumn(
        frozen: frozen,
        title: title,
        field: field,
        type: TrinaColumnType.text(),
        readOnly: true,
        width: width,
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
      textColumn('Active', 'isActive', 100),
      for (final column in _permissionColumns)
        textColumn(
          column.title,
          column.field,
          column.title.length > 12 ? 190 : 110,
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
            icon: Icon(
              Icons.more_vert,
              color: Theme.of(context).iconTheme.color,
            ),
            color: Theme.of(
              context,
            ).extension<ThemeColors>()?.appContainerBackground,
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
              final textColor = Theme.of(context).textTheme.bodyLarge?.color;
              return <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'Edit',
                  child: Text('Edit', style: TextStyle(color: textColor)),
                ),
                PopupMenuItem<String>(
                  value: 'Delete',
                  child: Text('Delete', style: TextStyle(color: textColor)),
                ),
                PopupMenuItem<String>(
                  value: 'Reset',
                  child: Text(
                    'Reset Password',
                    style: TextStyle(color: textColor),
                  ),
                ),
              ];
            },
          );
        },
      ),
    ];

    String check(bool value) => value ? '✔️' : '❌';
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
