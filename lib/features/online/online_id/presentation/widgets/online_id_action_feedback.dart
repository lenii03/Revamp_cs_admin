import 'package:flutter/material.dart';

import '../../../../../core/notifications/dashboard_notification_center.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../bloc/online_id_state.dart';

/// Success/failure popups with the same wording as the old CS Admin.
void showOnlineIdActionResult(BuildContext context, OnlineIdState state) {
  final action = state.action;
  if (action == null) return;

  final succeeded = state.actionStatus == OnlineIdActionStatus.success;
  final name = switch (action) {
    OnlineIdAction.add => 'Create new',
    OnlineIdAction.edit => 'Edit',
    OnlineIdAction.delete => 'Delete',
  };
  final message = succeeded
      ? '$name online id success, please check for approval'
      : '$name online id failed, \n ${state.actionMessage}';

  DashboardNotificationCenter.instance.add(
    message: message.replaceAll(', \n ', ': '),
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

Future<bool> confirmOnlineIdSubmit(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const AppConfirmationDialog(
      title: 'Confirmation',
      message: 'Is the entered data accurate and ready to be submitted?',
      confirmLabel: 'Submit',
    ),
  );
  return confirmed ?? false;
}
