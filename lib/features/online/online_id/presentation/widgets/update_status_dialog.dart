import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/src/app_colors.dart';
import '../../domain/entities/online_user.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_event.dart';

const _statusLabels = [
  'Inactive',
  'Active',
  'Suspend Trading',
  'Suspend Login',
];

Future<void> showUpdateStatusDialog(BuildContext context, OnlineUser user) {
  final bloc = context.read<OnlineIdBloc>();
  return showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: LogId.mdiOnlineUpdateStatus),
    builder: (_) => UpdateStatusDialog(
      user: user,
      onSubmit: (status) =>
          bloc.add(UpdateOnlineIdStatus(loginId: user.loginId, status: status)),
    ),
  );
}

/// Like the old app: no confirmation, the dialog closes before the request.
class UpdateStatusDialog extends StatefulWidget {
  const UpdateStatusDialog({
    super.key,
    required this.user,
    required this.onSubmit,
  });

  final OnlineUser user;
  final ValueChanged<int> onSubmit;

  @override
  State<UpdateStatusDialog> createState() => _UpdateStatusDialogState();
}

class _UpdateStatusDialogState extends State<UpdateStatusDialog> {
  int? _status;

  @override
  void initState() {
    super.initState();
    final current = widget.user.status;
    _status = current >= 0 && current < _statusLabels.length ? current : null;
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

    Widget row(String label, Widget child) => Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(label, style: TextStyle(color: textColor)),
        ),
        Expanded(child: child),
      ],
    );

    final fieldDecoration = InputDecoration(
      isDense: true,
      filled: true,
      fillColor: inputBgColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: borderColor),
      ),
    );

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
                  'Update Status Online User',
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
            row(
              'Login Id',
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: inputBgColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  widget.user.loginId,
                  style: TextStyle(color: textColor),
                ),
              ),
            ),
            const SizedBox(height: 16),
            row(
              'Status',
              DropdownButtonFormField<int>(
                initialValue: _status,
                autofocus: true,
                isExpanded: true,
                decoration: fieldDecoration,
                dropdownColor: dialogBgColor,
                style: TextStyle(color: textColor, fontSize: 14),
                items: [
                  for (var i = 0; i < _statusLabels.length; i++)
                    DropdownMenuItem(value: i, child: Text(_statusLabels[i])),
                ],
                onChanged: (value) => setState(() => _status = value),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: WLog.logged(LogId.btnOnlineStatusCancel, () => Navigator.pop(context)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textColor,
                    side: BorderSide(color: borderColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _status == null
                      ? null
                      : () {
                          WLog.click(LogId.btnOnlineStatusUpdate);
                          Navigator.pop(context);
                          widget.onSubmit(_status!);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Update',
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
  }
}
