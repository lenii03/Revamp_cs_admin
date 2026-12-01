import 'package:flutter/material.dart';

import '../../../../../core/notifications/dashboard_notification_center.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../bloc/online_id_state.dart';

/// Success/failure popups with the same wording as the old CS Admin.
void showOnlineIdActionResult(BuildContext context, OnlineIdState state) {
  final action = state.action;
  if (action == null) return;

  final succeeded = state.actionStatus == OnlineIdActionStatus.success;
  final error = state.actionMessage;
  String approval(String name) => succeeded
      ? '$name online id success, please check for approval'
      : '$name online id failed, \n $error';
  // Like the old app: the server message on success.
  String reset(String what) => succeeded
      ? (error.isEmpty ? 'Reset $what success' : error)
      : 'Reset $what with LoginId : ${state.actionTarget} failed \n $error';
  final message = switch (action) {
    OnlineIdAction.add => approval('Create new'),
    OnlineIdAction.edit => approval('Edit'),
    OnlineIdAction.delete => approval('Delete'),
    OnlineIdAction.updateStatus =>
      succeeded ? 'Update Status user success' : 'Failed, $error',
    OnlineIdAction.sendEmail =>
      succeeded
          ? 'Sending email success'
          : 'Sending email with LoginId : ${state.actionTarget} Failed \n $error',
    OnlineIdAction.link =>
      succeeded ? 'Done. Awaiting Approval' : 'Link failed, $error',
    OnlineIdAction.resetPassword => reset('Password'),
    OnlineIdAction.resetPin => reset('PIN'),
  };

  DashboardNotificationCenter.instance.add(
    message: message.replaceAll(RegExp(r',?\s*\n\s*'), ': '),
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
