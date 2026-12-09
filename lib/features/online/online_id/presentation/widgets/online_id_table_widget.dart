import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';
import '../../../../../core/utils/app_date_formatter.dart';
import '../../../../../shared/widgets/app_data_grid.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../../domain/entities/online_user.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_state.dart';

class OnlineIdTableWidget extends StatelessWidget {
  const OnlineIdTableWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Container(
      width: double.infinity,
      decoration: palette.panel(),
      child: BlocBuilder<OnlineIdBloc, OnlineIdState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.users != current.users,
        builder: (context, state) {
          if (state.isLoading || state.status == OnlineIdStatus.initial) {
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
                style: TextStyle(color: palette.subText),
              ),
            );
          }
          return _buildTable(context, state.users);
        },
      ),
    );
  }

  Widget _buildTable(BuildContext context, List<OnlineUser> users) {
    final palette = AppPalette.of(context);
    final usersByLoginId = {for (final user in users) user.loginId: user};

    Widget text(String value, {Color? color, FontWeight? weight}) => Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: color, fontWeight: weight, fontSize: 13),
    );

    // Approved: a cyan check. Otherwise no mark, but the same space stays
    // empty so the text lines up in every row. An empty value shows a dash.
    TrinaColumnRenderer approvalRenderer(bool? Function(OnlineUser) approved) =>
        (renderContext) {
          final value = renderContext.cell.value.toString().trim();
          final empty = value.isEmpty || value == '-';
          final user =
              usersByLoginId[renderContext.row.cells['loginId']?.value];
          final verified = !empty && user != null && approved(user) == true;
          return Row(
            children: [
              SizedBox(
                width: 22,
                child: verified
                    ? Tooltip(
                        message: 'Verified',
                        child: Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: palette.accent,
                        ),
                      )
                    : null,
              ),
              Expanded(
                child: empty
                    ? text('-', color: palette.subText)
                    : text(value),
              ),
            ],
          );
        };

    Widget statusRenderer(TrinaColumnRendererContext renderContext) {
      final value = renderContext.cell.value.toString();
      final color = switch (value) {
        'Inactive' => palette.error,
        'Active' => palette.success,
        'Suspend Trading' => Colors.orange,
        'Suspend Login' => palette.warning,
        _ => palette.muted,
      };
      return Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(child: text(value, weight: FontWeight.w500)),
        ],
      );
    }

    Widget loginTypeRenderer(TrinaColumnRendererContext renderContext) => Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: palette.border),
        ),
        child: Text(
          renderContext.cell.value.toString(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: palette.text,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );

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
      column('Login Type', 'loginType', 160, renderer: loginTypeRenderer),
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
      activatedColor: palette.accent.withValues(
        alpha: palette.isDark ? 0.24 : 0.16,
      ),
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
