import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/authorization/app_permission.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../../domain/entities/online_user.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_event.dart';
import 'add_edit_online_id_dialog.dart';
import 'link_account_dialog.dart';
import 'update_status_dialog.dart';

/// Online Id actions shared by the buttons and the table shortcuts.
/// [accessName] is the action name the old app shows in access messages.
enum OnlineIdCommand {
  create('Create'),
  edit('Edit'),
  delete('Delete'),
  resetPassword('Reset Password'),
  resetPin('Reset PIN'),
  updateStatus('Update status'),
  sendEmail('Send Email Pembukaan Account'),
  linkAccount('link account');

  const OnlineIdCommand(this.accessName);
  final String accessName;
}

void runOnlineIdCommand(BuildContext context, OnlineIdCommand command) {
  final user = context.read<OnlineIdBloc>().state.selectedUser;
  final hasFullAccess = AppPermissionGate.canCreateOnlineUsers;
  final hasDemoOnlyAccess =
      !hasFullAccess && AppPermissionGate.canCreateDemoAccounts;

  if (command == OnlineIdCommand.linkAccount) {
    if (user == null) return _showSelectUser(context);
    if (user.loginType != 1) {
      return _showWarning(context, 'Only client accounts can be linked');
    }
    if (!hasFullAccess) {
      return _showWarning(context, "You don't have access to link account");
    }
    return _showLinkAccountDialog(context, user);
  }

  if (!hasFullAccess && !hasDemoOnlyAccess) {
    return _showWarning(
      context,
      "You don't have access to ${command.accessName} ",
    );
  }
  if (command == OnlineIdCommand.create) {
    showAddEditOnlineIdDialog(context, demoOnly: hasDemoOnlyAccess);
    return;
  }
  if (user == null) return _showSelectUser(context);
  if (hasDemoOnlyAccess && user.loginType != 0) {
    return _showWarning(
      context,
      'You can only ${command.accessName} a Demo account',
    );
  }

  switch (command) {
    case OnlineIdCommand.edit:
      showAddEditOnlineIdDialog(
        context,
        demoOnly: hasDemoOnlyAccess,
        user: user,
      );
    case OnlineIdCommand.delete:
      _showDeleteDialog(context, user);
    case OnlineIdCommand.resetPassword:
      _showResetDialog(context, 'Reset Password', user.loginId);
    case OnlineIdCommand.resetPin:
      _showResetDialog(context, 'Reset PIN', user.loginId);
    case OnlineIdCommand.updateStatus:
      showUpdateStatusDialog(context, user);
    case OnlineIdCommand.sendEmail:
      _confirmSendEmail(context, user);
    case OnlineIdCommand.create || OnlineIdCommand.linkAccount:
      break;
  }
}

void _showSelectUser(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text("Please select a user from the table first."),
      backgroundColor: Colors.orange,
    ),
  );
}

void _showWarning(BuildContext context, String message) {
  showDialog<void>(
    context: context,
    builder: (_) => AppNoticeDialog(
      title: 'Information',
      message: message,
      type: AppNoticeType.warning,
    ),
  );
}

Future<void> _confirmSendEmail(BuildContext context, OnlineUser user) async {
  final bloc = context.read<OnlineIdBloc>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => AppConfirmationDialog(
      title: 'Send Email',
      message:
          'Are you sure want send email \n [LoginId : ${user.loginId} & Email: ${user.email}]?',
      confirmLabel: 'Send',
    ),
  );
  if (confirmed ?? false) bloc.add(SendOpeningAccountEmail(user.loginId));
}

void _showLinkAccountDialog(BuildContext context, OnlineUser user) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => LinkAccountDialog(
      user: user,
      onSave: (payload) => context.read<OnlineIdBloc>().add(
        OnlineIdEvent.linkOnlineIdAccounts(payload),
      ),
    ),
  );
}

void _showDeleteDialog(BuildContext context, OnlineUser user) {
  showDialog(
    context: context,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final dialogBgColor = isDark
          ? AppColors.systemGroupedBackgroundDark
          : AppColors.white;
      final textColor = isDark ? Colors.white : AppColors.black;
      final subTextColor = isDark
          ? AppColors.secondaryTextColorDark
          : AppColors.secondaryTextColorLight;
      final borderColor = isDark
          ? AppColors.separatorDark
          : AppColors.lighterGrey;

      return Dialog(
        backgroundColor: dialogBgColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.amber,
                size: 64,
              ),
              const SizedBox(height: 16),
              Text(
                'Delete User',
                style: TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure want delete\n[LoginId : ${user.loginId} & Email: ${user.email}]?',
                style: TextStyle(color: subTextColor),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textColor,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<OnlineIdBloc>().add(
                        OnlineIdEvent.deleteOnlineId(user),
                      );
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    child: const Text(
                      'Confirm',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

void _showResetDialog(
  BuildContext context,
  String actionTitle,
  String loginId,
) {
  final isPassword = actionTitle == 'Reset Password';
  showDialog(
    context: context,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final dialogBgColor = isDark
          ? AppColors.systemGroupedBackgroundDark
          : AppColors.white;
      final textColor = isDark ? Colors.white : AppColors.black;
      final inputBgColor = isDark
          ? AppColors.systemBackgroundDark
          : AppColors.backgroundLight;
      final borderColor = isDark
          ? AppColors.separatorDark
          : AppColors.lighterGrey;

      return Dialog(
        backgroundColor: dialogBgColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    actionTitle,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(ctx),
                    child: const Icon(
                      Icons.close,
                      color: AppColors.destructiveRedDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: Text('Login Id', style: TextStyle(color: textColor)),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: inputBgColor,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(loginId, style: TextStyle(color: textColor)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textColor,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final bloc = context.read<OnlineIdBloc>();
                      final navigator = Navigator.of(ctx);
                      final confirmed = await showDialog<bool>(
                        context: ctx,
                        builder: (_) => AppConfirmationDialog(
                          title: 'Confirmation',
                          message:
                              'Are you sure you want to reset ${isPassword ? 'Password' : 'PIN'}?',
                          confirmLabel: 'Submit',
                        ),
                      );
                      if (!(confirmed ?? false)) return;
                      bloc.add(
                        OnlineIdEvent.resetOnlineId(
                          loginId: loginId,
                          resetType: isPassword ? 'password' : 'pin',
                        ),
                      );
                      navigator.pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Submit',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
