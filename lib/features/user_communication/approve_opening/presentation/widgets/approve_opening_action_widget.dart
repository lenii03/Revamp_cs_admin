import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/core/notifications/dashboard_notification_center.dart';
import 'package:el_csadmin/shared/widgets/app_notice_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/src/app_colors.dart';
import '../bloc/approve_opening_bloc.dart';
import '../bloc/approve_opening_event.dart';
import '../bloc/approve_opening_state.dart';
import 'approve_opening_account_dialog.dart';

class ApproveOpeningActionWidget extends StatelessWidget {
  const ApproveOpeningActionWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ApproveOpeningBloc, ApproveOpeningState>(
      listenWhen: (previous, current) => previous.noticeId != current.noticeId,
      listener: _showResult,
      buildWhen: (previous, current) => previous.isSending != current.isSending,
      builder: (context, state) {
        final isSending = state.isSending;
        return Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final managementActions = Wrap(
                  spacing: 12.0,
                  runSpacing: 8,
                  children: [
                    _ActionButton(
                      'Add',
                      Icons.add,
                      onPressed: isSending
                          ? null
                          : WLog.logged(LogId.btnOpeningAdd, () => _add(context)),
                    ),
                    _ActionButton(
                      'Remove',
                      Icons.remove,
                      onPressed: isSending
                          ? null
                          : WLog.logged(LogId.btnOpeningRemove, () => _remove(context)),
                    ),
                    _ActionButton(
                      'Clear',
                      Icons.clear_all,
                      onPressed: isSending
                          ? null
                          : WLog.logged(LogId.btnOpeningClear, () => _clear(context)),
                    ),
                  ],
                );
                final emailActions = Wrap(
                  spacing: 12.0,
                  runSpacing: 8,
                  children: [
                    _ActionButton(
                      'Send Email',
                      Icons.email_outlined,
                      isPrimary: true,
                      onPressed: isSending ? null : () => _send(context),
                    ),
                    _ActionButton(
                      'Send Email To All',
                      Icons.mark_email_read_outlined,
                      isPrimary: true,
                      onPressed: isSending ? null : () => _sendAll(context),
                    ),
                  ],
                );

                if (constraints.maxWidth < 780) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      managementActions,
                      const SizedBox(height: 10),
                      emailActions,
                    ],
                  );
                }
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [managementActions, emailActions],
                );
              },
            ),
            if (isSending) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(color: AppColors.primaryColor),
              const SizedBox(height: 4),
              const Text('Sending Email...'),
            ],
          ],
        );
      },
    );
  }

  void _showResult(BuildContext context, ApproveOpeningState state) {
    DashboardNotificationCenter.instance.add(
      message: state.notice.replaceAll(RegExp(r'\s*\n\s*'), ': '),
      success: !state.noticeIsError,
    );
    showDialog<void>(
      context: context,
      builder: (_) => AppNoticeDialog(
        title: state.noticeIsError ? 'Failed' : 'Success',
        message: state.notice,
        type: state.noticeIsError ? AppNoticeType.error : AppNoticeType.success,
      ),
    );
  }

  Future<bool> _confirm(
    BuildContext context,
    String message,
    String confirmLabel,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AppConfirmationDialog(
            title: 'Confirmation',
            message: message,
            confirmLabel: confirmLabel,
          ),
        ) ??
        false;
  }

  void _warn(BuildContext context, String message) {
    showDialog<void>(
      context: context,
      builder: (_) => AppNoticeDialog(
        title: 'Warning',
        message: message,
        type: AppNoticeType.warning,
      ),
    );
  }

  void _add(BuildContext context) {
    showAddOpeningAccountDialog(context);
  }

  void _remove(BuildContext context) {
    final bloc = context.read<ApproveOpeningBloc>();
    if (bloc.state.selected == null) {
      _warn(context, 'Please select a Login Id first!');
      return;
    }
    bloc.add(const RemoveSelectedAccount());
  }

  Future<void> _clear(BuildContext context) async {
    final bloc = context.read<ApproveOpeningBloc>();
    if (bloc.state.staged.isEmpty) {
      _warn(context, 'All selected data already clear');
      return;
    }
    if (await _confirm(
      context,
      'Really want to clear all selected data?',
      'Clear All',
    )) {
      bloc.add(const ClearStaging());
    }
  }

  Future<void> _send(BuildContext context) async {
    final bloc = context.read<ApproveOpeningBloc>();
    final selected = bloc.state.selected;
    if (selected == null) {
      _warn(context, 'Data empty, please select data first');
      return;
    }
    if (await _confirm(
      context,
      'Really want to send email\n [Account Id : ${selected.custId} Email : ${selected.email}]?',
      'Send',
    )) {
      bloc.add(const SendEmailToSelected());
    }
  }

  Future<void> _sendAll(BuildContext context) async {
    final bloc = context.read<ApproveOpeningBloc>();
    if (bloc.state.staged.isEmpty) {
      _warn(context, "Data empty, can't send email");
      return;
    }
    if (await _confirm(
      context,
      'Really want to send email to all data?\n'
          'A maximum of ${ApproveOpeningBloc.maxEmailsPerSend} emails is sent per process.',
      'Send All',
    )) {
      bloc.add(const SendEmailToAll());
    }
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton(
    this.title,
    this.icon, {
    required this.onPressed,
    this.isPrimary = false,
  });

  final String title;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isPrimary
        ? AppColors.primaryColor
        : isDark
        ? const Color(0xFF2A2A36)
        : AppColors.separatorLight;
    final textColor = isPrimary
        ? Colors.white
        : isDark
        ? AppColors.textColorDark
        : AppColors.black;

    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: textColor, size: 18),
      label: Text(
        title,
        style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: bgColor,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
    );
  }
}
