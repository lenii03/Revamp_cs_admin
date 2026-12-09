import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_bloc.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_event.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_state.dart';
import 'package:el_csadmin/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/notifications/dashboard_notification_center.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../widgets/send_email_forgot_table_widget.dart';

class SendEmailForgotPage extends StatelessWidget {
  const SendEmailForgotPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          locator<SendEmailForgotBloc>()..add(const FetchSendEmailData()),
      child: BlocConsumer<SendEmailForgotBloc, SendEmailForgotState>(
        listenWhen: (previous, current) =>
            previous.isActionInProgress && !current.isActionInProgress,
        listener: _showActionResult,
        builder: (context, state) {
          final palette = AppPalette.of(context);
          final pendingCount = state.pendingCount;
          final isBusy = state.isLoading || state.isActionInProgress;
          final loaded = state.status == SendEmailForgotStatus.success;
          int countOf(int status) =>
              state.dataList.where((item) => item.status == status).length;
          return Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'User Communication  /  Send Email Forgot PIN',
                  style: TextStyle(color: palette.subText, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    // The title takes the free space, so the buttons stay at
                    // the right edge.
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Send Email Forgot PIN & Password',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.text,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          _CountChip(count: state.dataList.length),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (pendingCount > 0) ...[
                      SizedBox(
                        height: 40,
                        child: OutlinedButton.icon(
                          onPressed: isBusy
                              ? null
                              : () =>
                                    _confirmClearPending(context, pendingCount),
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 18,
                          ),
                          label: Text('Clear Pending ($pendingCount)'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.error,
                            backgroundColor: palette.error.withValues(
                              alpha: 0.08,
                            ),
                            side: BorderSide(
                              color: palette.error.withValues(alpha: 0.35),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppPalette.controlRadius,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    SizedBox(
                      height: 40,
                      child: OutlinedButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => context.read<SendEmailForgotBloc>().add(
                                const FetchSendEmailData(),
                              ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Refresh'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          foregroundColor: palette.text,
                          iconColor: palette.accent,
                          backgroundColor: palette.surface,
                          side: BorderSide(color: palette.border),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppPalette.controlRadius,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Reset requests waiting for an email. Double-click a pending request to send it.',
                  style: TextStyle(color: palette.subText, fontSize: 14),
                ),
                if (loaded && state.dataList.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _StatusSummary(
                        label: 'Pending',
                        count: countOf(1),
                        color: palette.warning,
                      ),
                      _StatusSummary(
                        label: 'Email sent',
                        count: countOf(2),
                        color: palette.success,
                      ),
                      _StatusSummary(
                        label: 'Rejected',
                        count: countOf(0),
                        color: palette.error,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                Expanded(child: _body(context, state)),
                if (state.isActionInProgress) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(color: palette.accent),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, SendEmailForgotState state) {
    final palette = AppPalette.of(context);
    if (state.isLoading || state.status == SendEmailForgotStatus.initial) {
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
              onPressed: () => context.read<SendEmailForgotBloc>().add(
                const FetchSendEmailData(),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reload'),
            ),
          ],
        ),
      );
    }
    return SendEmailForgotTableWidget(dataList: state.dataList);
  }

  void _showActionResult(BuildContext context, SendEmailForgotState state) {
    final succeeded = state.actionStatus == SendEmailForgotActionStatus.success;
    final name = state.actionTarget?.actionLabel ?? '';
    final String message;
    if (state.action == SendEmailForgotAction.clearPending) {
      message = succeeded
          ? 'Pending local history cleared.'
          : 'Failed to clear pending local history: ${state.actionMessage}';
    } else {
      message = succeeded
          ? 'Send Email Forgot $name Success'
          : 'Send Email Forgot $name Failed \n ${state.actionMessage}';
    }

    DashboardNotificationCenter.instance.add(
      message: message.replaceAll(RegExp(r'\s*\n\s*'), ': '),
      success: succeeded,
    );
    showDialog<void>(
      context: context,
      builder: (_) => AppNoticeDialog(
        title: succeeded ? 'Success' : 'Failed',
        message: message,
        type: succeeded ? AppNoticeType.success : AppNoticeType.error,
      ),
    );
  }

  Future<void> _confirmClearPending(
    BuildContext context,
    int pendingCount,
  ) async {
    final bloc = context.read<SendEmailForgotBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmationDialog(
        title: 'Clear Pending Requests?',
        message:
            'This will permanently remove $pendingCount pending request${pendingCount == 1 ? '' : 's'} from local CS Admin history. It will not affect the server.',
        confirmLabel: 'Clear Pending',
        isDestructive: true,
      ),
    );
    if (confirmed ?? false) bloc.add(const ClearPendingRequests());
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: palette.control,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: palette.subText,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// A small box with a colored dot, a status name and how many rows have it.
class _StatusSummary extends StatelessWidget {
  const _StatusSummary({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: palette.subText, fontSize: 13)),
          const SizedBox(width: 10),
          Text(
            '$count',
            style: TextStyle(
              color: palette.text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
