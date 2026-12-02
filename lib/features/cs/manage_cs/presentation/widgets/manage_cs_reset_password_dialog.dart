import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../core/utils/app_validators.dart';
import '../../domain/entities/manage_cs_params.dart';
import '../../domain/entities/manage_cs_user.dart';
import '../bloc/manage_cs_bloc.dart';
import '../bloc/manage_cs_event.dart';
import '../bloc/manage_cs_state.dart';
import 'manage_cs_action_feedback.dart';
import 'manage_cs_form_fields.dart';

Future<void> showManageCsResetPasswordDialog(
  BuildContext context,
  ManageCsUser user,
) {
  final bloc = context.read<ManageCsBloc>();
  return showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: LogId.mdiManageCsAddEdit),
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: ManageCsResetPasswordDialog(user: user, parentContext: context),
    ),
  );
}

class ManageCsResetPasswordDialog extends StatefulWidget {
  const ManageCsResetPasswordDialog({
    super.key,
    required this.user,
    required this.parentContext,
  });

  final ManageCsUser user;
  final BuildContext parentContext;

  @override
  State<ManageCsResetPasswordDialog> createState() =>
      _ManageCsResetPasswordDialogState();
}

class _ManageCsResetPasswordDialogState
    extends State<ManageCsResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  var _autovalidateMode = AutovalidateMode.disabled;
  late final TextEditingController _email;
  final _retypeEmail = TextEditingController();
  final _newPassword = TextEditingController();
  final _retypePassword = TextEditingController();
  final _newPasswordFocus = FocusNode();
  final _retypePasswordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.user.email);
  }

  @override
  void dispose() {
    _email.dispose();
    _retypeEmail.dispose();
    _newPassword.dispose();
    _retypePassword.dispose();
    _newPasswordFocus.dispose();
    _retypePasswordFocus.dispose();
    super.dispose();
  }

  /// Validates the form and, when invalid, keeps showing the errors.
  bool _validate() {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) setState(() => _autovalidateMode = AutovalidateMode.always);
    return valid;
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    if (!await confirmManageCsSubmit(context)) return;
    if (!mounted) return;

    context.read<ManageCsBloc>().add(
      ResetPasswordCsUser(
        ResetCsPasswordParams(
          loginId: widget.user.loginId,
          password: _retypePassword.text,
        ),
      ),
    );
  }

  void _onResult(BuildContext context, ManageCsState state) {
    if (state.actionStatus == ManageCsActionStatus.success) {
      Navigator.of(context).pop();
      showManageCsActionResult(widget.parentContext, state);
    } else {
      showManageCsActionResult(context, state);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark
        ? AppColors.textColorDark
        : AppColors.textColorLight;
    final secondaryTextColor = isDark
        ? AppColors.secondaryTextColorDark
        : AppColors.secondaryTextColorLight;

    return BlocConsumer<ManageCsBloc, ManageCsState>(
      listenWhen: (previous, current) =>
          current.action == ManageCsAction.resetPassword &&
          previous.actionStatus == ManageCsActionStatus.inProgress &&
          current.actionStatus != ManageCsActionStatus.inProgress,
      listener: _onResult,
      buildWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus,
      builder: (context, state) {
        return ManageCsDialogFrame(
          title: 'Reset Password',
          width: 600,
          isSubmitting:
              state.isActionInProgress &&
              state.action == ManageCsAction.resetPassword,
          onSubmit: _submit,
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidateMode,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ManageCsFormRow(
                  label: 'Login Id',
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      widget.user.loginId,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                ManageCsFormRow(
                  label: 'Email',
                  child: ManageCsTextField(
                    controller: _email,
                    readOnly: true,
                    validator: AppValidators.email,
                  ),
                ),
                ManageCsFormRow(
                  label: 'Retype Email',
                  child: ManageCsTextField(
                    controller: _retypeEmail,
                    autofocus: true,
                    hint: 'Retype Email',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (value) =>
                        AppValidators.retypeEmail(value, _email.text),
                    onFieldSubmitted: (_) => _newPasswordFocus.requestFocus(),
                  ),
                ),
                ManageCsFormRow(
                  label: 'New Password',
                  child: ManageCsTextField(
                    controller: _newPassword,
                    focusNode: _newPasswordFocus,
                    hint: 'Insert Password',
                    isPassword: true,
                    textInputAction: TextInputAction.next,
                    validator: AppValidators.newPassword,
                    onFieldSubmitted: (_) =>
                        _retypePasswordFocus.requestFocus(),
                  ),
                ),
                ManageCsFormRow(
                  label: 'Retype Password',
                  child: ManageCsTextField(
                    controller: _retypePassword,
                    focusNode: _retypePasswordFocus,
                    hint: 'Insert Password',
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    validator: (value) =>
                        AppValidators.retypePassword(value, _newPassword.text),
                    onFieldSubmitted: (value) {
                      if (AppValidators.retypePassword(
                            value,
                            _newPassword.text,
                          ) ==
                          null) {
                        _submit();
                      } else {
                        // Show why Enter did not save and stay on the field.
                        _validate();
                        _retypePasswordFocus.requestFocus();
                      }
                    },
                  ),
                ),
                ManageCsFormRow(
                  label: '',
                  child: Text(
                    '*note\nPassword must be 6 - 20 characters.\nPassword must be combination upper and lower case.\nPassword must not contain spaces.',
                    style: TextStyle(
                      color: secondaryTextColor,
                      fontSize: 12,
                      height: 1.5,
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
