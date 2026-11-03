import 'package:el_csadmin/shared/widgets/app_data_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';

import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/app_date_formatter.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../../domain/entities/forgot_email_request.dart';
import '../bloc/send_email_bloc.dart';
import '../bloc/send_email_event.dart';

class SendEmailForgotTableWidget extends StatelessWidget {
  const SendEmailForgotTableWidget({super.key, required this.dataList});

  final List<ForgotEmailRequest> dataList;

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<ThemeColors>();
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: themeColors?.appContainerBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: dataList.isEmpty
          ? Center(
              child: Text(
                'No user data found.',
                style: TextStyle(color: themeColors?.unselectedLabel),
              ),
            )
          : _buildTable(context),
    );
  }

  Future<void> _confirmSend(
    BuildContext context,
    ForgotEmailRequest request,
  ) async {
    final bloc = context.read<SendEmailForgotBloc>();
    final name = request.actionLabel;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmationDialog(
        title: 'Send Email Forgot $name',
        message:
            'Are you sure want to send email forgot $name \n [LoginId : ${request.loginId} & Email: ${request.email}]?',
        confirmLabel: 'Send',
      ),
    );
    if (confirmed ?? false) bloc.add(SendForgotEmail(request));
  }

  Widget _buildTable(BuildContext context) {
    Widget actionRenderer(TrinaColumnRendererContext renderContext) {
      final action = renderContext.cell.value.toString();
      final color = switch (action) {
        'PIN' => Colors.greenAccent,
        'Password' => Colors.orangeAccent,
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
      final (color, icon) = switch (status) {
        'Pending' => (const Color(0xFFE58A9B), Icons.schedule_rounded),
        'Email Send' => (
          const Color(0xFF22C55E),
          Icons.mark_email_read_outlined,
        ),
        'Rejected' => (const Color(0xFFEF4444), Icons.cancel_outlined),
        _ => (Colors.grey, Icons.help_outline_rounded),
      };
      return Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: color.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 14),
                const SizedBox(width: 4),
                Text(
                  status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    TrinaColumn column(
      String title,
      String field,
      double width, {
      TrinaColumnRenderer? renderer,
    }) => TrinaColumn(
      title: title,
      field: field,
      type: TrinaColumnType.text(),
      width: width,
      minWidth: width,
      renderer: renderer,
      readOnly: true,
    );

    // Identity keys: the row index changes when a column is sorted.
    final requestsByRow = Map<TrinaRow, ForgotEmailRequest>.identity();
    final rows = dataList.map((item) {
      final row = TrinaRow(
        cells: {
          'action': TrinaCell(value: item.actionLabel),
          'loginId': TrinaCell(value: item.loginId),
          'email': TrinaCell(value: item.email),
          'loginType': TrinaCell(value: item.loginTypeLabel),
          'createDate': TrinaCell(
            value: AppDateFormatter.millisToDayMonthYear(item.createDate),
          ),
          'sendDate': TrinaCell(
            value: AppDateFormatter.millisToDayMonthYear(item.sendDate),
          ),
          'status': TrinaCell(value: item.statusLabel),
        },
      );
      requestsByRow[row] = item;
      return row;
    }).toList();

    return AppDataGrid(
      key: ValueKey(dataList),
      columns: [
        column('Action', 'action', 100, renderer: actionRenderer),
        column('Login Id', 'loginId', 130),
        column('Email', 'email', 240),
        column('Login Type', 'loginType', 150),
        column('Create Date', 'createDate', 110),
        column('Send Date', 'sendDate', 110),
        column('Status', 'status', 170, renderer: statusRenderer),
      ],
      rows: rows,
      autoSizeMode: TrinaAutoSizeMode.scale,
      hideUnneededScrollbars: true,
      onRowDoubleTap: (row) {
        final request = requestsByRow[row];
        if (request != null && !request.isSent) _confirmSend(context, request);
      },
    );
  }
}
