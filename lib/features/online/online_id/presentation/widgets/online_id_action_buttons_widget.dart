import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_commands.dart';
import 'package:flutter/material.dart';
import '../../../../../core/theme/src/app_colors.dart';

class OnlineIdActionButtonsWidget extends StatelessWidget {
  const OnlineIdActionButtonsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final primaryActions = <Widget>[
          _buildActionButton(
            context,
            "Add",
            Icons.add,
            OnlineIdCommand.create,
            isPrimary: true,
          ),
          _buildActionButton(context, "Edit", Icons.edit, OnlineIdCommand.edit),
          _buildActionButton(
            context,
            "Delete",
            Icons.delete,
            OnlineIdCommand.delete,
            isDestructive: true,
          ),
          _buildActionButton(
            context,
            "Reset Password",
            Icons.lock_reset,
            OnlineIdCommand.resetPassword,
          ),
          _buildActionButton(
            context,
            "Reset PIN",
            Icons.pin,
            OnlineIdCommand.resetPin,
          ),
          _buildActionButton(
            context,
            "Update Status",
            Icons.manage_accounts,
            OnlineIdCommand.updateStatus,
          ),
          _buildActionButton(
            context,
            "Send Email Pembukaan Account",
            Icons.mark_email_read_outlined,
            OnlineIdCommand.sendEmail,
          ),
        ];
        final linkAccount = _buildActionButton(
          context,
          "Link Account",
          Icons.link,
          OnlineIdCommand.linkAccount,
          isPrimary: true,
        );

        if (constraints.maxWidth < 700) {
          return Wrap(
            spacing: 12.0,
            runSpacing: 12.0,
            children: [...primaryActions, linkAccount],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: primaryActions,
              ),
            ),
            const SizedBox(width: 12),
            linkAccount,
          ],
        );
      },
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String title,
    IconData icon,
    OnlineIdCommand command, {
    bool isPrimary = false,
    bool isDestructive = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color bgColor = isDark ? const Color(0xFF2A2A36) : AppColors.lighterGrey;
    Color textColor = isDark ? AppColors.textColorDark : AppColors.black;

    if (isPrimary) {
      bgColor = AppColors.primaryColor;
      textColor = Colors.white;
    } else if (isDestructive) {
      bgColor = AppColors.destructiveRedDark.withValues(alpha: 0.2);
      textColor = AppColors.destructiveRedDark;
    }

    return ElevatedButton.icon(
      onPressed: () {
        WLog.click(_logId(command));
        runOnlineIdCommand(context, command);
      },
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

/// Update Status and Send Email were row menu items in the old CS Admin, so they
/// keep the old menu ids.
String _logId(OnlineIdCommand command) => switch (command) {
  OnlineIdCommand.create => LogId.btnOnlineAdd,
  OnlineIdCommand.edit => LogId.btnOnlineEdit,
  OnlineIdCommand.delete => LogId.btnOnlineDelete,
  OnlineIdCommand.resetPassword => LogId.btnOnlineResetPassword,
  OnlineIdCommand.resetPin => LogId.btnOnlineResetPin,
  OnlineIdCommand.updateStatus => LogId.btnOnlineDropDownUpdateStatus,
  OnlineIdCommand.sendEmail => LogId.btnOnlineDropDownSendEmail,
  OnlineIdCommand.linkAccount => LogId.btnOnlineLinkAccount,
};
