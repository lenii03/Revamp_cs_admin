import 'package:flutter/material.dart';

import '../../../../../core/notifications/dashboard_notification_center.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../bloc/approval_state.dart';

/// Success/failure popups with the same wording as the old CS Admin.
void showApprovalActionResult(BuildContext context, ApprovalScreenState state) {
  final action = state.action;
  if (action == null) return;

  final succeeded = state.actionStatus == ApprovalActionStatus.success;
  final error = state.actionMessage;
  final String message;
  if (succeeded) {
    final name = action == ApprovalAction.approve ? 'Approve' : 'Reject';
    message = state.refreshFailed
        ? '$name item success, but the list could not be refreshed.'
        : '$name item success';
  } else {
    message = action == ApprovalAction.approve
        ? 'Approve item failed \n $error'
        : 'Reject item failed $error';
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
