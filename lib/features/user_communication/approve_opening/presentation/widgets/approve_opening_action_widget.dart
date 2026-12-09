import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/core/notifications/dashboard_notification_center.dart';
import 'package:el_csadmin/shared/widgets/app_notice_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../shared/widgets/app_palette.dart';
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
        final palette = AppPalette.of(context);
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
          decoration: palette.panel(),
          child: Column(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final managementActions = Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const _SelectedLabel(),
                      _ActionButton(
                        'Add',
                        Icons.add_rounded,
                        onPressed: isSending
                            ? null
                            : WLog.logged(
                                LogId.btnOpeningAdd,
                                () => _add(context),
                              ),
                      ),
                      _ActionButton(
                        'Remove',
                        Icons.remove_rounded,
                        onPressed: isSending
                            ? null
                            : WLog.logged(
                                LogId.btnOpeningRemove,
                                () => _remove(context),
                              ),
                      ),
                      _ActionButton(
                        'Clear',
                        Icons.clear_all_rounded,
                        onPressed: isSending
                            ? null
                            : WLog.logged(
                                LogId.btnOpeningClear,
                                () => _clear(context),
                              ),
                      ),
                    ],
                  );
                  final emailActions = Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _ActionButton(
                        'Send Email',
                        Icons.email_outlined,
                        kind: _ButtonKind.outline,
                        onPressed: isSending ? null : () => _send(context),
                      ),
                      _ActionButton(
                        'Send Email To All',
                        Icons.send_rounded,
                        kind: _ButtonKind.primary,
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
                    children: [
                      Flexible(child: managementActions),
                      emailActions,
                    ],
                  );
                },
              ),
              if (isSending) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(color: palette.accent),
                const SizedBox(height: 4),
                Text(
                  'Sending Email...',
                  style: TextStyle(color: palette.subText, fontSize: 12),
                ),
              ],
            ],
          ),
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

enum _ButtonKind { neutral, outline, primary }

class _ActionButton extends StatelessWidget {
  const _ActionButton(
    this.title,
    this.icon, {
    required this.onPressed,
    this.kind = _ButtonKind.neutral,
  });

  final String title;
  final IconData icon;
  final VoidCallback? onPressed;
  final _ButtonKind kind;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final (background, foreground, border) = switch (kind) {
      _ButtonKind.primary => (
        palette.accent,
        const Color(0xFF04232B),
        palette.accent,
      ),
      _ButtonKind.outline => (
        palette.accent.withValues(alpha: 0.1),
        palette.accent,
        palette.accent,
      ),
      _ButtonKind.neutral => (palette.surface, palette.text, palette.border),
    };

    return SizedBox(
      height: 38,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: foreground, size: 17),
        label: Text(
          title,
          style: TextStyle(
            color: foreground,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          side: BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          elevation: 0,
        ),
      ),
    );
  }
}

/// The account that Remove and Send Email act on.
class _SelectedLabel extends StatelessWidget {
  const _SelectedLabel();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return BlocBuilder<ApproveOpeningBloc, ApproveOpeningState>(
      buildWhen: (previous, current) => previous.selected != current.selected,
      builder: (context, state) {
        final selected = state.selected;
        if (selected == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: SizedBox(
            height: 38,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Selected',
                  style: TextStyle(color: palette.subText, fontSize: 13),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    selected.loginId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
