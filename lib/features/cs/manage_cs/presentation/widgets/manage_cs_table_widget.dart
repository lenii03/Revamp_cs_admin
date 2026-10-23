import 'dart:async';

import 'package:el_csadmin/core/notifications/dashboard_notification_center.dart';
import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/data/local/session_service.dart';
import 'package:el_csadmin/features/cs/manage_cs/presentation/bloc/manage_cs_event.dart';
import 'package:el_csadmin/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../shared/widgets/app_data_grid.dart';
import '../../domain/entities/manage_cs_user.dart';
import '../bloc/manage_cs_bloc.dart';
import '../bloc/manage_cs_state.dart';

class ManageCsTableWidget extends StatelessWidget {
  const ManageCsTableWidget({super.key});

  void _showActionNotification(
    BuildContext context, {
    required String message,
    required bool success,
  }) {
    DashboardNotificationCenter.instance.add(
      message: message,
      success: success,
    );

    final overlay = Overlay.of(context);
    late final OverlayEntry notificationOverlay;
    Timer? notificationTimer;

    void hideNotification() {
      notificationTimer?.cancel();
      notificationOverlay.remove();
    }

    notificationOverlay = OverlayEntry(
      builder: (overlayContext) => Positioned(
        top: 92,
        right: 220,
        child: Material(
          color: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 270),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: success
                  ? const Color(0xFF123C37)
                  : const Color(0xFF4A2028),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: success
                    ? const Color(0xFF2EBDAD)
                    : const Color(0xFFFF647C),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.24),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  success ? Icons.check_circle_outline : Icons.error_outline,
                  size: 18,
                  color: success
                      ? const Color(0xFF5DE0D0)
                      : const Color(0xFFFF8A9B),
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: hideNotification,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(Icons.close, color: Colors.white70, size: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(notificationOverlay);
    notificationTimer = Timer(const Duration(seconds: 4), hideNotification);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).extension<ThemeColors>()?.appContainerBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.separatorDark
              : AppColors.separatorLight,
        ),
      ),
      child: BlocBuilder<ManageCsBloc, ManageCsState>(
        builder: (context, state) {
          if (state.isLoading && state.csUsers.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryDark),
            );
          } else if (state.hasError && state.csUsers.isEmpty) {
            return Center(
              child: Text(
                state.errorMessage,
                style: const TextStyle(color: AppColors.destructiveRedDark),
              ),
            );
          } else {
            if (state.csUsers.isEmpty) {
              return const Center(
                child: Text(
                  "No Data",
                  style: TextStyle(color: AppColors.secondaryTextColorDark),
                ),
              );
            }
            return _buildDataTable(context, state.csUsers);
          }
        },
      ),
    );
  }

  Widget _buildDataTable(BuildContext context, List<ManageCsUser> dataList) {
    final List<TrinaColumn> columns = [
      TrinaColumn(
        frozen: TrinaColumnFrozen.start,
        title: 'LoginId',
        field: 'loginId',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 120,
      ),
      TrinaColumn(
        frozen: TrinaColumnFrozen.start,
        title: 'Employee Id',
        field: 'employeeId',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 120,
      ),
      TrinaColumn(
        title: 'Email',
        field: 'email',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 220,
      ),
      TrinaColumn(
        title: 'Active',
        field: 'isActive',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 100,
      ),
      TrinaColumn(
        title: 'CS',
        field: 'isCs',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 100,
      ),
      TrinaColumn(
        title: 'Online',
        field: 'isOnline',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 100,
      ),
      TrinaColumn(
        title: 'Approve',
        field: 'approve',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 100,
      ),
      TrinaColumn(
        title: 'Demo',
        field: 'demo',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 100,
      ),
      TrinaColumn(
        title: 'CS Logs',
        field: 'csLogs',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 110,
      ),
      TrinaColumn(
        title: 'Opening Account',
        field: 'openingAccount',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 150,
      ),
      TrinaColumn(
        title: 'Reports',
        field: 'reports',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 110,
      ),
      TrinaColumn(
        title: 'Send OLUser Disclaimer',
        field: 'sendDisclaimer',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 200,
      ),
      TrinaColumn(
        title: 'Customer Ratio',
        field: 'customerRatio',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 140,
      ),
      TrinaColumn(
        title: 'Created',
        field: 'created',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 180,
      ),
      TrinaColumn(
        title: 'Last Modified',
        field: 'lastModified',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 180,
      ),
      TrinaColumn(
        title: 'Last Login',
        field: 'lastLogin',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 180,
      ),
      TrinaColumn(
        title: 'Created By',
        field: 'createdBy',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 130,
      ),
      TrinaColumn(
        title: 'Modified By',
        field: 'modifiedBy',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 130,
      ),
      TrinaColumn(
        title: '',
        field: 'action',
        type: TrinaColumnType.text(),
        width: 60,
        readOnly: true,
        frozen: TrinaColumnFrozen.end,
        enableSorting: false,
        enableContextMenu: false,
        enableDropToResize: false,
        enableColumnDrag: false,
        enableEditingMode: false,
        renderer: (rendererContext) {
          final loginIdStr =
              rendererContext.row.cells['loginId']?.value.toString() ?? '';
          return PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert,
              color: Theme.of(context).iconTheme.color,
            ),
            color: Theme.of(
              context,
            ).extension<ThemeColors>()?.appContainerBackground,
            onSelected: (String result) {
              if (result == 'Edit') {
                final userObject = dataList.firstWhere(
                  (user) => user.loginId == loginIdStr,
                  orElse: () => dataList.first,
                );
                _showEditUserDialog(context, userObject);
              } else if (result == 'Delete') {
                _showDeleteDialog(context, loginIdStr);
              } else if (result == 'Reset') {
                final userObject = dataList.firstWhere(
                  (user) => user.loginId == loginIdStr,
                  orElse: () => dataList.first,
                );
                _showResetPasswordDialog(context, userObject);
              }
            },
            itemBuilder: (BuildContext context) {
              final textColor = Theme.of(context).textTheme.bodyLarge?.color;
              return <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'Edit',
                  child: Text('Edit', style: TextStyle(color: textColor)),
                ),
                PopupMenuItem<String>(
                  value: 'Delete',
                  child: Text('Delete', style: TextStyle(color: textColor)),
                ),
                PopupMenuItem<String>(
                  value: 'Reset',
                  child: Text(
                    'Reset Password',
                    style: TextStyle(color: textColor),
                  ),
                ),
              ];
            },
          );
        },
      ),
    ];

    final List<TrinaRow> rows = dataList.map((csUser) {
      return TrinaRow(
        cells: {
          'loginId': TrinaCell(value: csUser.loginId),
          'employeeId': TrinaCell(value: csUser.employeeId),
          'email': TrinaCell(value: csUser.email),
          'isActive': TrinaCell(value: csUser.isActive ? 'Yes' : 'No'),
          'isCs': TrinaCell(value: csUser.isCs ? 'Yes' : 'No'),
          'isOnline': TrinaCell(value: csUser.isOnline ? 'Yes' : 'No'),
          'approve': TrinaCell(value: csUser.hasApprove ? '✔️' : '❌'),
          'demo': TrinaCell(value: csUser.hasDemo ? '✔️' : '❌'),
          'csLogs': TrinaCell(value: csUser.hasCsLogs ? '✔️' : '❌'),
          'openingAccount': TrinaCell(
            value: csUser.hasOpeningAccount ? '✔️' : '❌',
          ),
          'reports': TrinaCell(value: csUser.hasReports ? '✔️' : '❌'),
          'sendDisclaimer': TrinaCell(
            value: csUser.hasSendDisclaimer ? '✔️' : '❌',
          ),
          'customerRatio': TrinaCell(
            value: csUser.hasCustomerRatio ? '✔️' : '❌',
          ),
          'created': TrinaCell(value: csUser.created),
          'lastModified': TrinaCell(value: csUser.lastModified),
          'lastLogin': TrinaCell(value: csUser.lastLogin),
          'createdBy': TrinaCell(value: csUser.createdBy),
          'modifiedBy': TrinaCell(value: csUser.modifiedBy),
          'action': TrinaCell(value: ''),
        },
      );
    }).toList();

    return AppDataGrid(
      key: ValueKey(dataList),
      columns: columns,
      rows: rows,
      enableHeaderTools: false,
      selectingMode: TrinaGridSelectingMode.row,
    );
  }

  void _showDeleteDialog(BuildContext context, String loginId) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final textColor = isDark
            ? AppColors.textColorDark
            : AppColors.textColorLight;
        final secondaryTextColor = isDark
            ? AppColors.secondaryTextColorDark
            : AppColors.secondaryTextColorLight;
        final surfaceColor = isDark
            ? AppColors.systemGroupedBackgroundDark
            : AppColors.systemGroupedBackgroundLight;
        final separatorColor = isDark
            ? AppColors.separatorDark
            : AppColors.separatorLight;
        return Dialog(
          backgroundColor: surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Container(
            width: 450,
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.systemOrangeDark,
                  size: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  'Delete Customer Service Account',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Are you sure want to delete customer service account $loginId?',
                  style: TextStyle(color: secondaryTextColor),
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
                        side: BorderSide(color: separatorColor),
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
                        final deletedBy = locator<SessionService>().read(
                          SessionKey.loginId,
                        );
                        if (deletedBy.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'The active CS Login ID was not found. Please log in again.',
                              ),
                            ),
                          );
                          return;
                        }
                        context.read<ManageCsBloc>().add(
                          DeleteCsUser(loginId: loginId, deletedBy: deletedBy),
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
                        style: TextStyle(color: AppColors.textWhite),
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

  void _showEditUserDialog(BuildContext context, ManageCsUser user) {
    final cEmployeeId = TextEditingController(text: user.employeeId);
    final cEmail = TextEditingController(text: user.email);
    final cRetypeEmail = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final manageCsBloc = context.read<ManageCsBloc>();

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final textColor = isDark
            ? AppColors.textColorDark
            : AppColors.textColorLight;
        final surfaceColor = isDark
            ? AppColors.systemGroupedBackgroundDark
            : AppColors.systemGroupedBackgroundLight;
        final separatorColor = isDark
            ? AppColors.separatorDark
            : AppColors.separatorLight;
        final permissionValues = List<bool>.generate(
          9,
          (index) => (user.permissions & (1 << index)) != 0,
        );
        bool suspended = !user.isActive;

        return StatefulBuilder(
          builder: (stateContext, setState) {
            return Dialog(
              backgroundColor: surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                width: 650,
                padding: const EdgeInsets.all(28.0),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Align(
                            alignment: Alignment.center,
                            child: Text(
                              'Edit user',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: InkWell(
                              onTap: () => Navigator.pop(ctx),
                              child: const Icon(
                                Icons.close,
                                color: AppColors.destructiveRedDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      _buildFormRow(
                        ctx,
                        'Login Id',
                        Text(
                          user.loginId,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      _buildFormRow(
                        ctx,
                        'Employee Id',
                        _buildTextField(
                          ctx,
                          '',
                          controller: cEmployeeId,
                          maxLength: 32,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z0-9._-]'),
                            ),
                          ],
                          validator: (value) => _validateRequired(
                            value,
                            fieldName: 'Employee Id',
                            maxLength: 32,
                          ),
                        ),
                      ),
                      _buildFormRow(
                        ctx,
                        'Email',
                        _buildTextField(
                          ctx,
                          '',
                          controller: cEmail,
                          maxLength: 100,
                          keyboardType: TextInputType.emailAddress,
                          validator: _validateEmail,
                        ),
                      ),
                      _buildFormRow(
                        ctx,
                        'Retype Email',
                        _buildTextField(
                          ctx,
                          '',
                          controller: cRetypeEmail,
                          hint: 'Retype Email',
                          maxLength: 100,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            final error = _validateEmail(value);
                            if (error != null) return error;
                            return value!.trim() != cEmail.text.trim()
                                ? 'Emails do not match'
                                : null;
                          },
                        ),
                      ),

                      _buildFormRow(
                        ctx,
                        'Permissions',
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: List.generate(9, (index) {
                            const labels = [
                              'Create CS Login',
                              'Create Online User',
                              'Approve Online User',
                              'Create Only Demo Account',
                              'View CS Logs',
                              'Approval Opening Account',
                              'View Report',
                              'Send OL User Disclaimer',
                              'View Customer Ratio',
                            ];

                            return SizedBox(
                              width: 210,
                              child: _buildCheckboxRow(
                                ctx,
                                labels[index],
                                permissionValues[index],
                                (value) => setState(
                                  () =>
                                      permissionValues[index] = value ?? false,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      _buildFormRow(
                        ctx,
                        'Status',
                        _buildCheckboxRow(
                          ctx,
                          'Suspended',
                          suspended,
                          (val) => setState(() => suspended = val!),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: textColor,
                              side: BorderSide(color: separatorColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text('Close'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: () {
                              if (formKey.currentState!.validate()) {
                                final modifiedBy = locator<SessionService>()
                                    .read(SessionKey.loginId);
                                if (modifiedBy.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'The active CS Login ID was not found. Please log in again.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                var newPermissions = 0;
                                for (
                                  var index = 0;
                                  index < permissionValues.length;
                                  index++
                                ) {
                                  if (permissionValues[index]) {
                                    newPermissions |= 1 << index;
                                  }
                                }
                                final payload = {
                                  "LoginId": user.loginId,
                                  "EmployeeId": cEmployeeId.text.trim(),
                                  "Email": cEmail.text.trim(),
                                  "Permissions": newPermissions,
                                  "Status": suspended ? 0 : 1,
                                  "ModifiedBy": modifiedBy,
                                };

                                manageCsBloc.add(EditCsUser(payload));
                                Navigator.pop(ctx);
                              }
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
                              'Save',
                              style: TextStyle(
                                color: AppColors.textWhite,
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
          },
        );
      },
    );
  }

  Widget _buildFormRow(BuildContext context, String label, Widget content) {
    final textColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textColorDark
        : AppColors.textColorLight;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: SizedBox(
              width: 140,
              child: Text(
                label,
                style: TextStyle(color: textColor, fontSize: 13),
              ),
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context,
    String initialValue, {
    TextEditingController? controller,
    String? hint,
    bool isPassword = false,
    String? Function(String?)? validator,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    TextInputType? keyboardType,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark
        ? AppColors.textColorDark
        : AppColors.textColorLight;
    final surfaceColor = isDark
        ? AppColors.systemBackgroundDark
        : AppColors.systemBackgroundLight;
    final separatorColor = isDark
        ? AppColors.separatorDark
        : AppColors.separatorLight;
    final hintColor = isDark
        ? AppColors.secondaryTextColorDark
        : AppColors.secondaryTextColorLight;
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: TextFormField(
        controller: controller,
        initialValue: controller == null ? initialValue : null,
        obscureText: isPassword,
        validator: validator,
        maxLength: maxLength,
        inputFormatters: inputFormatters,
        keyboardType: keyboardType,
        style: TextStyle(color: textColor, fontSize: 13),
        textAlignVertical: TextAlignVertical.center,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          counterText: '',
          hintStyle: TextStyle(color: hintColor, fontSize: 13),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderSide: BorderSide(color: separatorColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: separatorColor),
          ),
          errorStyle: const TextStyle(
            color: AppColors.destructiveRedDark,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildCheckboxRow(
    BuildContext context,
    String label,
    bool value,
    Function(bool?) onChanged,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark
        ? AppColors.textColorDark
        : AppColors.textColorLight;
    final separatorColor = isDark
        ? AppColors.separatorDark
        : AppColors.separatorLight;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primaryColor,
            checkColor: AppColors.textWhite,
            side: BorderSide(color: separatorColor),
          ),
        ),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(color: textColor, fontSize: 13)),
      ],
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';
    if (email.length > 100) return 'Email must be at most 100 characters';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Invalid email format';
    }
    return null;
  }

  String? _validateRequired(
    String? value, {
    String fieldName = 'Field',
    int? maxLength,
  }) {
    final normalized = value?.trim() ?? '';
    if (normalized.isEmpty) return '$fieldName is required';
    if (maxLength != null && normalized.length > maxLength) {
      return '$fieldName must be at most $maxLength characters';
    }
    return null;
  }

  void _showResetPasswordDialog(BuildContext context, ManageCsUser user) {
    final formKey = GlobalKey<FormState>();
    final cRetypeEmail = TextEditingController();
    final cNewPassword = TextEditingController();
    final cRetypePassword = TextEditingController();
    final bloc = context.read<ManageCsBloc>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final textColor = isDark
            ? AppColors.textColorDark
            : AppColors.textColorLight;
        final secondaryTextColor = isDark
            ? AppColors.secondaryTextColorDark
            : AppColors.secondaryTextColorLight;
        final surfaceColor = isDark
            ? AppColors.systemGroupedBackgroundDark
            : AppColors.systemGroupedBackgroundLight;
        final separatorColor = isDark
            ? AppColors.separatorDark
            : AppColors.separatorLight;
        return BlocProvider.value(
          value: bloc,
          child: BlocListener<ManageCsBloc, ManageCsState>(
            listenWhen: (previous, current) =>
                previous.status == ManageCsStatus.loading &&
                current.status != ManageCsStatus.loading,
            listener: (listenerContext, state) {
              if (state.status == ManageCsStatus.success) {
                Navigator.of(dialogContext).pop();
                _showActionNotification(
                  context,
                  message: 'Password reset successfully for ${user.loginId}.',
                  success: true,
                );
              } else if (state.status == ManageCsStatus.failure) {
                _showActionNotification(
                  context,
                  message: state.errorMessage.isEmpty
                      ? 'Unable to reset the password. Please try again.'
                      : state.errorMessage,
                  success: false,
                );
              }
            },
            child: Dialog(
              backgroundColor: surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                width: 600,
                padding: const EdgeInsets.all(28.0),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Align(
                            alignment: Alignment.center,
                            child: Text(
                              'Reset Password',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: InkWell(
                              onTap: () => Navigator.pop(dialogContext),
                              child: const Icon(
                                Icons.close,
                                color: AppColors.destructiveRedDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      _buildFormRow(
                        dialogContext,
                        'Login Id',
                        Text(
                          user.loginId,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      _buildFormRow(
                        dialogContext,
                        'Email',
                        Text(user.email, style: TextStyle(color: textColor)),
                      ),

                      _buildFormRow(
                        dialogContext,
                        'Retype Email',
                        _buildTextField(
                          dialogContext,
                          '',
                          controller: cRetypeEmail,
                          hint: 'Retype Email',
                          maxLength: 100,
                          keyboardType: TextInputType.emailAddress,
                          validator: (val) =>
                              val != user.email ? 'Email does not match' : null,
                        ),
                      ),

                      _buildFormRow(
                        dialogContext,
                        'New Password',
                        _buildTextField(
                          dialogContext,
                          '',
                          controller: cNewPassword,
                          hint: 'Insert Password',
                          isPassword: true,
                          maxLength: 64,
                          validator: (val) {
                            if (val == null || val.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            if (!RegExp(
                              r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).+$',
                            ).hasMatch(val)) {
                              return 'Must combine upper, lower case, and numbers';
                            }
                            return null;
                          },
                        ),
                      ),

                      _buildFormRow(
                        dialogContext,
                        'Retype Password',
                        _buildTextField(
                          dialogContext,
                          '',
                          controller: cRetypePassword,
                          hint: 'Insert Password',
                          isPassword: true,
                          maxLength: 64,
                          validator: (val) => val != cNewPassword.text
                              ? 'Password does not match'
                              : null,
                        ),
                      ),

                      _buildFormRow(
                        dialogContext,
                        '',
                        Text(
                          '*note\nPassword must be at least 6 characters.\nPassword must be combination upper and lower case.\nPassword must be at least have a number.',
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: textColor,
                              side: BorderSide(color: separatorColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text('Close'),
                          ),
                          const SizedBox(width: 12),
                          BlocBuilder<ManageCsBloc, ManageCsState>(
                            builder: (context, state) => ElevatedButton(
                              onPressed: state.isLoading
                                  ? null
                                  : () {
                                      if (formKey.currentState!.validate()) {
                                        final modifiedBy =
                                            locator<SessionService>().read(
                                              SessionKey.loginId,
                                            );
                                        if (modifiedBy.isEmpty) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'The active CS Login ID was not found. Please log in again.',
                                              ),
                                            ),
                                          );
                                          return;
                                        }
                                        final payload = {
                                          'LoginId': user.loginId,
                                          'Password': cRetypePassword.text,
                                          'ModifiedBy': modifiedBy,
                                        };
                                        bloc.add(ResetPasswordCsUser(payload));
                                      }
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
                              child: state.isLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.textWhite,
                                      ),
                                    )
                                  : const Text(
                                      'Save',
                                      style: TextStyle(
                                        color: AppColors.textWhite,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
