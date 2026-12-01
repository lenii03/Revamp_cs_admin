import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/app_date_formatter.dart';
import '../../../../../shared/widgets/app_data_grid.dart';
import '../../domain/entities/online_user.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_state.dart';

class OnlineIdTableWidget extends StatelessWidget {
  const OnlineIdTableWidget({super.key});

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
      child: BlocBuilder<OnlineIdBloc, OnlineIdState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.users != current.users,
        builder: (context, state) {
          if (state.isLoading || state.status == OnlineIdStatus.initial) {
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
                    onPressed: () => context.read<OnlineIdBloc>().add(
                      const FetchOnlineIds(),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Reload'),
                  ),
                ],
              ),
            );
          }
          if (state.users.isEmpty) {
            return Center(
              child: Text(
                "No user data found.",
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).extension<ThemeColors>()?.unselectedLabel,
                ),
              ),
            );
          }
          return _buildTable(context, state.users);
        },
      ),
    );
  }

  Widget _buildTable(BuildContext context, List<OnlineUser> users) {
    final defaultTextColor = Theme.of(context).textTheme.bodyLarge?.color;
    final usersByLoginId = {for (final user in users) user.loginId: user};

    Color? approvalColor(bool? approved) => switch (approved) {
      true => Colors.green,
      false => Colors.red,
      null => defaultTextColor,
    };

    Widget text(String value, {Color? color, FontWeight? weight}) => Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: color, fontWeight: weight, fontSize: 13),
    );

    TrinaColumnRenderer approvalRenderer(bool? Function(OnlineUser) approved) =>
        (renderContext) {
          final user =
              usersByLoginId[renderContext.row.cells['loginId']?.value];
          return text(
            renderContext.cell.value.toString(),
            color: approvalColor(user == null ? null : approved(user)),
          );
        };

    Widget statusRenderer(TrinaColumnRendererContext renderContext) {
      final value = renderContext.cell.value.toString();
      final color = switch (value) {
        'Inactive' => Colors.red,
        'Active' => Colors.green,
        'Suspend Trading' => Colors.orange,
        'Suspend Login' => Colors.amber,
        _ => defaultTextColor,
      };
      return text(value, color: color, weight: FontWeight.bold);
    }

    Widget flagRenderer(TrinaColumnRendererContext renderContext) => Center(
      child: Text(
        renderContext.cell.value == 'Y' ? '✔️' : '❌',
        style: const TextStyle(fontSize: 14),
      ),
    );

    TrinaColumn column(
      String title,
      String field,
      double width, {
      TrinaColumnFrozen frozen = TrinaColumnFrozen.none,
      TrinaColumnRenderer? renderer,
    }) => TrinaColumn(
      frozen: frozen,
      title: title,
      field: field,
      type: TrinaColumnType.text(),
      width: width,
      renderer: renderer,
      readOnly: true,
    );

    final columns = [
      column('Login Id', 'loginId', 120, frozen: TrinaColumnFrozen.start),
      column(
        'Email',
        'email',
        220,
        frozen: TrinaColumnFrozen.start,
        renderer: approvalRenderer((user) => user.isEmailApproved),
      ),
      column('Email Approved At', 'emailApprovedAt', 160),
      column(
        'Handphone No',
        'phoneNumber',
        150,
        renderer: approvalRenderer((user) => user.isPhoneNumberApproved),
      ),
      column('Handphone No Approved At', 'phoneNumberApprovedAt', 200),
      column('Birth Date', 'birthDate', 120),
      column('Login Type', 'loginType', 160),
      column('Status', 'status', 150, renderer: statusRenderer),
      column('PWD Retry', 'errorPwdRetry', 100),
      column('PIN Retry', 'errorPinRetry', 100),
      column('Account Expired', 'accountExpired', 150),
      column('Created At', 'created', 120),
      column('Sales Or Branch', 'salesOrBranch', 150),
      column('View Only', 'viewOnly', 110, renderer: flagRenderer),
      column('Syariah', 'syariah', 100, renderer: flagRenderer),
      column('Delayed', 'delayed', 100, renderer: flagRenderer),
      column('VIP', 'vip', 100, renderer: flagRenderer),
      column('Research', 'research', 100, renderer: flagRenderer),
      column('Announcement', 'announcement', 130, renderer: flagRenderer),
    ];

    String flag(bool value) => value ? 'Y' : 'N';
    String orDash(String value) => value.isEmpty ? '-' : value;

    final rows = users.map((user) {
      return TrinaRow(
        cells: {
          'loginId': TrinaCell(value: user.loginId),
          'email': TrinaCell(value: user.email),
          'emailApprovedAt': TrinaCell(value: orDash(user.emailApprovedAt)),
          'phoneNumber': TrinaCell(value: user.phoneNumber),
          'phoneNumberApprovedAt': TrinaCell(
            value: orDash(user.phoneNumberApprovedAt),
          ),
          'birthDate': TrinaCell(value: orDash(user.birthDate)),
          'loginType': TrinaCell(value: user.loginTypeLabel),
          'status': TrinaCell(value: user.statusLabel),
          'errorPwdRetry': TrinaCell(value: user.errorPwdRetry.toString()),
          'errorPinRetry': TrinaCell(value: user.errorPinRetry.toString()),
          'accountExpired': TrinaCell(
            value: user.accountExpired.isEmpty
                ? 'Never Expired'
                : AppDateFormatter.toDayMonthYear(user.accountExpired),
          ),
          'created': TrinaCell(
            value: AppDateFormatter.toDayMonthYear(user.created),
          ),
          'salesOrBranch': TrinaCell(value: orDash(user.salesId)),
          'viewOnly': TrinaCell(value: flag(user.viewOnly)),
          'syariah': TrinaCell(value: flag(user.syariah)),
          'delayed': TrinaCell(value: flag(user.delayed)),
          'vip': TrinaCell(value: flag(user.vip)),
          'research': TrinaCell(value: flag(user.research)),
          'announcement': TrinaCell(value: flag(user.announcement)),
        },
      );
    }).toList();

    return AppDataGrid(
      key: ValueKey(users),
      columns: columns,
      rows: rows,
      mode: TrinaGridMode.selectWithOneTap,
      onSelected: (event) {
        // Resolve by LoginId: the row index changes when a column is sorted.
        final TrinaRow? row = event.row;
        final loginId = row?.cells['loginId']?.value?.toString();
        context.read<OnlineIdBloc>().add(
          SelectOnlineId(loginId == null ? null : usersByLoginId[loginId]),
        );
      },
    );
  }
}
