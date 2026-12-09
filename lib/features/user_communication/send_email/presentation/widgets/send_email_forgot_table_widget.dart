import 'package:el_csadmin/shared/widgets/app_data_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';

import '../../../../../core/utils/app_date_formatter.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../../domain/entities/forgot_email_request.dart';
import '../bloc/send_email_bloc.dart';
import '../bloc/send_email_event.dart';

class SendEmailForgotTableWidget extends StatelessWidget {
  const SendEmailForgotTableWidget({super.key, required this.dataList});

  final List<ForgotEmailRequest> dataList;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: double.infinity,
      decoration: palette.panel(),
      child: dataList.isEmpty
          ? Center(
              child: Text(
                'No user data found.',
                style: TextStyle(color: palette.subText),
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
    final palette = AppPalette.of(context);

    // PIN: an indigo keypad tile. Password: a cyan lock tile.
    Widget actionRenderer(TrinaColumnRendererContext renderContext) {
      final action = renderContext.cell.value.toString();
      final (icon, color) = switch (action) {
        'PIN' => (Icons.pin_outlined, const Color(0xFF818CF8)),
        'Password' => (Icons.lock_outline_rounded, palette.accent),
        _ => (Icons.help_outline_rounded, palette.muted),
      };
      return Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withValues(alpha: palette.isDark ? 0.14 : 0.12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 8),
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

    // A soft pill with a dot: Pending amber, Email Send green, Rejected red.
    Widget statusRenderer(TrinaColumnRendererContext renderContext) {
      final status = renderContext.cell.value.toString();
      final color = switch (status) {
        'Pending' => palette.warning,
        'Email Send' => palette.success,
        'Rejected' => palette.error,
        _ => palette.muted,
      };
      return Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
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
        column('Login Type', 'loginType', 150, renderer: loginTypeRenderer),
        column('Create Date', 'createDate', 110),
        column('Send Date', 'sendDate', 110),
        column('Status', 'status', 170, renderer: statusRenderer),
      ],
      rows: rows,
      autoSizeMode: TrinaAutoSizeMode.scale,
      hideUnneededScrollbars: true,
      activatedColor: palette.accent.withValues(
        alpha: palette.isDark ? 0.24 : 0.16,
      ),
      onRowDoubleTap: (row) {
        final request = requestsByRow[row];
        if (request != null && !request.isSent) _confirmSend(context, request);
      },
    );
  }
}
