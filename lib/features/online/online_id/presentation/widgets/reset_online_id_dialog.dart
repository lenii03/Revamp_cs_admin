import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../shared/widgets/app_notice_dialog.dart';
import '../../../../../shared/widgets/ignore_key_repeat.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_event.dart';

Future<void> showResetOnlineIdDialog(
  BuildContext context, {
  required bool isPassword,
  required String loginId,
}) {
  final bloc = context.read<OnlineIdBloc>();
  return showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: LogId.mdiOnlineResetPwdOrPin),
    builder: (_) => ResetOnlineIdDialog(
      isPassword: isPassword,
      loginId: loginId,
      onSubmit: () => bloc.add(
        OnlineIdEvent.resetOnlineId(
          loginId: loginId,
          resetType: isPassword ? 'password' : 'pin',
        ),
      ),
    ),
  );
}

/// Enter activates Submit here and in the second confirmation.
class ResetOnlineIdDialog extends StatelessWidget {
  const ResetOnlineIdDialog({
    super.key,
    required this.isPassword,
    required this.loginId,
    required this.onSubmit,
  });

  final bool isPassword;
  final String loginId;
  final VoidCallback onSubmit;

  Future<void> _submit(BuildContext context) async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmationDialog(
        title: 'Confirmation',
        message:
            'Are you sure you want to reset ${isPassword ? 'Password' : 'PIN'}?',
        confirmLabel: 'Submit',
        autofocusConfirm: true,
      ),
    );
    if (!(confirmed ?? false)) return;
    onSubmit();
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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

    return IgnoreKeyRepeat(
      child: Dialog(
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
                    isPassword ? 'Reset Password' : 'Reset PIN',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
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
                    onPressed: WLog.logged(LogId.btnOnlineResetClose, () => Navigator.pop(context)),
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
                    autofocus: true,
                    onPressed: WLog.logged(
                      LogId.btnOnlineResetSubmit,
                      () => _submit(context),
                    ),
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
      ),
    );
  }
}
