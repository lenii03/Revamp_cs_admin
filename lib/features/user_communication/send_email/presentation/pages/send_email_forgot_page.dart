import 'package:el_csadmin/core/theme/src/app_colors.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_bloc.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_event.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_state.dart';
import 'package:el_csadmin/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/notifications/dashboard_notification_center.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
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
          final titleColor =
              Theme.of(context).textTheme.bodyLarge?.color ??
              AppColors.textColorDark;
          final pendingCount = state.pendingCount;
          final isBusy = state.isLoading || state.isActionInProgress;
          return Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Send Email Forgot PIN & Password (${state.dataList.length})',
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 20.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (pendingCount > 0) ...[
                      OutlinedButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => _confirmClearPending(context, pendingCount),
                        icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                        label: Text('Clear Pending ($pendingCount)'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.destructiveRedDark,
                          side: const BorderSide(
                            color: AppColors.destructiveRedDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: isBusy
                          ? null
                          : () => context.read<SendEmailForgotBloc>().add(
                              const FetchSendEmailData(),
                            ),
                      icon: const Icon(
                        Icons.refresh,
                        color: AppColors.primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Expanded(child: _body(context, state)),
                if (state.isActionInProgress) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(color: AppColors.primaryColor),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, SendEmailForgotState state) {
    if (state.isLoading || state.status == SendEmailForgotStatus.initial) {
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
