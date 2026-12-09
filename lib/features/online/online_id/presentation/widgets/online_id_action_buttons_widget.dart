import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_commands.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_state.dart';

enum _ButtonKind { neutral, primary, destructive }

class OnlineIdActionButtonsWidget extends StatelessWidget {
  const OnlineIdActionButtonsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: palette.panel(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final actions = <Widget>[
            const _SelectedLabel(),
            _buildActionButton(
              context,
              "Add",
              Icons.add_rounded,
              OnlineIdCommand.create,
              kind: _ButtonKind.primary,
            ),
            _buildActionButton(
              context,
              "Edit",
              Icons.edit_outlined,
              OnlineIdCommand.edit,
            ),
            _buildActionButton(
              context,
              "Reset Password",
              Icons.lock_reset_rounded,
              OnlineIdCommand.resetPassword,
            ),
            _buildActionButton(
              context,
              "Reset PIN",
              Icons.pin_outlined,
              OnlineIdCommand.resetPin,
            ),
            _buildActionButton(
              context,
              "Update Status",
              Icons.manage_accounts_outlined,
              OnlineIdCommand.updateStatus,
            ),
            _buildActionButton(
              context,
              "Send Email Pembukaan Account",
              Icons.mark_email_read_outlined,
              OnlineIdCommand.sendEmail,
            ),
            Container(
              width: 1,
              height: 24,
              margin: const EdgeInsets.symmetric(vertical: 7),
              color: palette.border,
            ),
            _buildActionButton(
              context,
              "Delete",
              Icons.delete_outline_rounded,
              OnlineIdCommand.delete,
              kind: _ButtonKind.destructive,
            ),
          ];
          final linkAccount = _buildActionButton(
            context,
            "Link Account",
            Icons.link_rounded,
            OnlineIdCommand.linkAccount,
            kind: _ButtonKind.primary,
          );

          if (constraints.maxWidth < 700) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [...actions, linkAccount],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: actions,
                ),
              ),
              const SizedBox(width: 8),
              linkAccount,
            ],
          );
        },
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String title,
    IconData icon,
    OnlineIdCommand command, {
    _ButtonKind kind = _ButtonKind.neutral,
  }) {
    final palette = AppPalette.of(context);
    final (background, foreground, border) = switch (kind) {
      _ButtonKind.primary => (
        palette.accent,
        const Color(0xFF04232B),
        palette.accent,
      ),
      _ButtonKind.destructive => (
        palette.error.withValues(alpha: 0.08),
        palette.error,
        palette.error.withValues(alpha: 0.35),
      ),
      _ButtonKind.neutral => (palette.surface, palette.text, palette.border),
    };

    return SizedBox(
      height: 38,
      child: OutlinedButton.icon(
        onPressed: () {
          WLog.click(_logId(command));
          runOnlineIdCommand(context, command);
        },
        icon: Icon(icon, color: foreground, size: 17),
        label: Text(
          title,
          style: TextStyle(
            color: foreground,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          side: BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
      ),
    );
  }
}

/// Shows which account the buttons act on: the selected row, or the first
/// row when nothing is selected (as [runOnlineIdCommand] does).
class _SelectedLabel extends StatelessWidget {
  const _SelectedLabel();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return BlocBuilder<OnlineIdBloc, OnlineIdState>(
      buildWhen: (previous, current) =>
          previous.selectedUser != current.selectedUser ||
          previous.users != current.users,
      builder: (context, state) {
        final user = onlineIdCommandTarget(state);
        if (user == null) return const SizedBox.shrink();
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
                    user.loginId,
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
