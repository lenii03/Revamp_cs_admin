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

const manageCsPermissionLabels = [
  'Create CS Login',
  'Create Online User',
  'Approve Online User',
  'Create Only Demo Account',
  'View CSLogs',
  'Approval Opening Account',
  'View Report',
  'Send OLUser Disclaimer',
  'View Customer Ratio',
];

Future<void> showManageCsUserFormDialog(
  BuildContext context, {
  ManageCsUser? user,
}) {
  final bloc = context.read<ManageCsBloc>();
  return showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: LogId.mdiManageCsAddEdit),
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: ManageCsUserFormDialog(user: user, parentContext: context),
    ),
  );
}

class ManageCsUserFormDialog extends StatefulWidget {
  const ManageCsUserFormDialog({
    super.key,
    required this.parentContext,
    this.user,
  });

  final BuildContext parentContext;

  /// Null for "Add new user", otherwise the user being edited.
  final ManageCsUser? user;

  @override
  State<ManageCsUserFormDialog> createState() => _ManageCsUserFormDialogState();
}

class _ManageCsUserFormDialogState extends State<ManageCsUserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  var _autovalidateMode = AutovalidateMode.disabled;
  late final TextEditingController _loginId;
  late final TextEditingController _employeeId;
  late final TextEditingController _email;
  final _retypeEmail = TextEditingController();
  final _employeeIdFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _retypeEmailFocus = FocusNode();
  final _loginIdFocus = FocusNode();
  late final List<bool> _permissions;
  late bool _isSuspended;

  bool get _isEdit => widget.user != null;
  ManageCsAction get _action =>
      _isEdit ? ManageCsAction.edit : ManageCsAction.add;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _loginId = TextEditingController(text: user?.loginId ?? '');
    _employeeId = TextEditingController(text: user?.employeeId ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _permissions = List.generate(
      manageCsPermissionLabels.length,
      (bit) => user?.hasPermissionBit(bit) ?? false,
    );
    _isSuspended = user?.isSuspended ?? false;
  }

  @override
  void dispose() {
    _loginId.dispose();
    _employeeId.dispose();
    _email.dispose();
    _retypeEmail.dispose();
    _loginIdFocus.dispose();
    _employeeIdFocus.dispose();
    _emailFocus.dispose();
    _retypeEmailFocus.dispose();
    super.dispose();
  }

  int get _permissionsValue {
    var value = 0;
    for (var bit = 0; bit < _permissions.length; bit++) {
      if (_permissions[bit]) value |= 1 << bit;
    }
    return value;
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

    final bloc = context.read<ManageCsBloc>();
    if (_isEdit) {
      bloc.add(
        EditCsUser(
          UpdateCsUserParams(
            loginId: widget.user!.loginId,
            employeeId: _employeeId.text.trim(),
            email: _email.text.trim(),
            permissions: _permissionsValue,
            isSuspended: _isSuspended,
          ),
        ),
      );
    } else {
      bloc.add(
        AddCsUser(
          CreateCsUserParams(
            loginId: _loginId.text.trim(),
            employeeId: _employeeId.text.trim(),
            email: _email.text.trim(),
            permissions: _permissionsValue,
            isSuspended: _isSuspended,
          ),
        ),
      );
    }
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
    final textColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textColorDark
        : AppColors.textColorLight;

    return BlocConsumer<ManageCsBloc, ManageCsState>(
      listenWhen: (previous, current) =>
          current.action == _action &&
          previous.actionStatus == ManageCsActionStatus.inProgress &&
          current.actionStatus != ManageCsActionStatus.inProgress,
      listener: _onResult,
      buildWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus,
      builder: (context, state) {
        return ManageCsDialogFrame(
          title: _isEdit ? 'Edit user' : 'Add new user',
          width: 650,
          isSubmitting: state.isActionInProgress && state.action == _action,
          onSubmit: _submit,
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidateMode,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ManageCsFormRow(
                  label: 'Login Id',
                  child: _isEdit
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            widget.user!.loginId,
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : ManageCsTextField(
                          controller: _loginId,
                          focusNode: _loginIdFocus,
                          autofocus: true,
                          hint: 'Insert Login Id',
                          textInputAction: TextInputAction.next,
                          validator: (value) =>
                              AppValidators.regularText(value, 'Login Id'),
                          onFieldSubmitted: (_) =>
                              _employeeIdFocus.requestFocus(),
                        ),
                ),
                ManageCsFormRow(
                  label: 'Employee Id',
                  child: ManageCsTextField(
                    controller: _employeeId,
                    focusNode: _employeeIdFocus,
                    autofocus: _isEdit,
                    hint: 'Insert Employee Id',
                    textInputAction: TextInputAction.next,
                    validator: AppValidators.employeeId,
                    onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                  ),
                ),
                ManageCsFormRow(
                  label: 'Email',
                  child: ManageCsTextField(
                    controller: _email,
                    focusNode: _emailFocus,
                    hint: 'Insert Email',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: AppValidators.email,
                    onFieldSubmitted: (_) => _retypeEmailFocus.requestFocus(),
                  ),
                ),
                ManageCsFormRow(
                  label: 'Retype Email',
                  child: ManageCsTextField(
                    controller: _retypeEmail,
                    focusNode: _retypeEmailFocus,
                    hint: 'Retype Email',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    validator: (value) =>
                        AppValidators.retypeEmail(value, _email.text),
                    onFieldSubmitted: (value) {
                      if (AppValidators.retypeEmail(value, _email.text) ==
                          null) {
                        _submit();
                      } else {
                        // Show why Enter did not save and stay on the field.
                        _validate();
                        _retypeEmailFocus.requestFocus();
                      }
                    },
                  ),
                ),
                ManageCsFormRow(
                  label: 'Permissions',
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: List.generate(manageCsPermissionLabels.length, (
                      bit,
                    ) {
                      return SizedBox(
                        width: 210,
                        child: ManageCsCheckbox(
                          label: manageCsPermissionLabels[bit],
                          value: _permissions[bit],
                          onChanged: (value) => setState(
                            () => _permissions[bit] = value ?? false,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                ManageCsFormRow(
                  label: 'Status',
                  child: ManageCsCheckbox(
                    label: 'Suspended',
                    value: _isSuspended,
                    onChanged: (value) =>
                        setState(() => _isSuspended = value ?? false),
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
