import 'package:flutter/material.dart';

import '../../../../../core/notifications/dashboard_notification_center.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../bloc/manage_cs_state.dart';

/// Success/failure popups with the same wording as the old CS Admin.
void showManageCsActionResult(BuildContext context, ManageCsState state) {
  final action = state.action;
  if (action == null) return;

  final succeeded = state.actionStatus == ManageCsActionStatus.success;
  final message = succeeded
      ? switch (action) {
          ManageCsAction.add => 'Add CS Account success',
          ManageCsAction.edit => 'Edit CS Account success',
          ManageCsAction.delete => 'Delete CS ${state.actionTarget} success',
          ManageCsAction.resetPassword => 'Reset Password CS Account success',
        }
      : switch (action) {
          ManageCsAction.add => 'Add CS Account failed, please retry',
          ManageCsAction.edit => 'Edit CS Account failed, please retry',
          ManageCsAction.delete => 'Delete CS account failed, please retry',
          ManageCsAction.resetPassword =>
            'Reset Password CS Account failed, please retry',
        };

  DashboardNotificationCenter.instance.add(
    message: succeeded ? message : '$message: ${state.actionError}',
    success: succeeded,
  );

  showDialog<void>(
    context: context,
    builder: (_) => AppNoticeDialog(
      title: succeeded ? 'Success' : 'Failed',
      message: succeeded ? message : '$message\n${state.actionError}',
      type: succeeded ? AppNoticeType.success : AppNoticeType.error,
    ),
  );
}

Future<bool> confirmManageCsSubmit(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const AppConfirmationDialog(
      title: 'Confirmation',
      message: 'Is the entered data accurate and ready to be submitted?',
      confirmLabel: 'Submit',
      // Enter on the last field opens this dialog; Enter again submits.
      autofocusConfirm: true,
    ),
  );
  return confirmed ?? false;
}
