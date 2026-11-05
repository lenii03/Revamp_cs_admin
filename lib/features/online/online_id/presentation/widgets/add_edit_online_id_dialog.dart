import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:el_csadmin/features/online/online_id/data/models/account_link_model.dart';
import 'package:el_csadmin/features/online/online_id/domain/repositories/online_id_repository.dart';
import 'package:el_csadmin/injector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../core/utils/app_date_formatter.dart';
import '../../../../../core/utils/app_validators.dart';
import '../../../../../shared/widgets/app_suggestion_field.dart';
import '../../domain/entities/online_user.dart';
import '../../domain/entities/online_user_params.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_event.dart';
import '../bloc/online_id_state.dart';
import 'online_id_action_feedback.dart';

/// [bloc] defaults to the page's OnlineIdBloc.
Future<void> showAddEditOnlineIdDialog(
  BuildContext context, {
  required bool demoOnly,
  OnlineUser? user,
  OnlineIdBloc? bloc,
  VoidCallback? onSaved,
}) {
  final onlineIdBloc = bloc ?? context.read<OnlineIdBloc>();
  return showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: LogId.mdiOnlineAddEdit),
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(
      value: onlineIdBloc,
      child: AddEditOnlineIdDialog(
        parentContext: context,
        demoOnly: demoOnly,
        user: user,
        onSaved: onSaved,
      ),
    ),
  );
}

class AddEditOnlineIdDialog extends StatefulWidget {
  final BuildContext parentContext;
  final bool demoOnly;
  final VoidCallback? onSaved;

  /// Null for "Create Online User", otherwise the user being edited.
  final OnlineUser? user;

  const AddEditOnlineIdDialog({
    super.key,
    required this.parentContext,
    this.demoOnly = false,
    this.user,
    this.onSaved,
  });

  @override
  State<AddEditOnlineIdDialog> createState() => _AddEditOnlineIdDialogState();
}

class _SearchOption {
  const _SearchOption(this.id, this.name);
  final String id;
  final String name;
  String get label => '$id - $name';
}

class _AddEditOnlineIdDialogState extends State<AddEditOnlineIdDialog> {
  final _formKey = GlobalKey<FormState>();
  var _autovalidateMode = AutovalidateMode.disabled;

  // Controllers
  late TextEditingController _loginIdCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _retypeEmailCtrl;
  late TextEditingController _handphoneCtrl;
  late TextEditingController _birthDateCtrl;
  late TextEditingController _expiredDateCtrl;
  late TextEditingController _accountSearchCtrl;
  final _salesBranchCtrl = TextEditingController();
  final _salesBranchFocus = FocusNode();

  // State Variables
  int _loginType = 0; // 0: Demo, 1: Client, 2: Sales, 3: Branch
  bool _neverExpired = false;
  DateTime? _birthDate;
  DateTime? _expiredDate;

  // Permissions Booleans
  bool _viewOnly = false;
  bool _syariah = false;
  bool _delayed = false;
  bool _vip = false;
  bool _research = false;
  bool _announcement = false;
  final List<AccountLinkModel> _accountLinks = [];
  final List<AccountLinkModel> _existingAccountLinks = [];
  final List<AccountLinkModel> _selectedAccountLinks = [];
  final List<AccountLinkModel> _unlinkedAccountLinks = [];
  bool _accountLinksLoading = false;
  bool _accountLinksLoaded = false;
  String? _accountLinksError;
  String _accountSearch = '';

  bool get _isEdit => widget.user != null;
  OnlineIdAction get _action =>
      _isEdit ? OnlineIdAction.edit : OnlineIdAction.add;
  bool get _isSales => _loginType == 2;
  bool get _isBranch => _loginType == 3 || _loginType == 5;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _loginIdCtrl = TextEditingController(text: user?.loginId ?? '');
    _emailCtrl = TextEditingController(text: user?.email ?? '');
    _retypeEmailCtrl = TextEditingController();
    _handphoneCtrl = TextEditingController(text: user?.phoneNumber ?? '');

    _birthDate = AppDateFormatter.tryParseLocal(user?.birthDate ?? '');
    _birthDateCtrl = TextEditingController(
      text: _birthDate == null
          ? ''
          : AppDateFormatter.toPickerText(_birthDate!),
    );

    // Like the old app: an empty AccountExpired means "Never Expired".
    _neverExpired = user != null && user.accountExpired.isEmpty;
    _expiredDate = _neverExpired
        ? null
        : AppDateFormatter.tryParseLocal(user?.accountExpired ?? '');
    _expiredDateCtrl = TextEditingController(
      text: _expiredDate == null
          ? ''
          : AppDateFormatter.toPickerText(_expiredDate!),
    );
    _accountSearchCtrl = TextEditingController();

    if (user != null) {
      _loginType = user.loginType;
      _salesBranchCtrl.text = user.salesId;
      _viewOnly = user.viewOnly;
      _syariah = user.syariah;
      _delayed = user.delayed;
      _vip = user.vip;
      _research = user.research;
      _announcement = user.announcement;
    }
    if (widget.demoOnly) _loginType = 0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadAccountLinks();
    });
  }

  @override
  void dispose() {
    _loginIdCtrl.dispose();
    _emailCtrl.dispose();
    _retypeEmailCtrl.dispose();
    _handphoneCtrl.dispose();
    _birthDateCtrl.dispose();
    _expiredDateCtrl.dispose();
    _accountSearchCtrl.dispose();
    _salesBranchCtrl.dispose();
    _salesBranchFocus.dispose();
    super.dispose();
  }

  Future<void> _loadAccountLinks() async {
    if (_accountLinksLoading || _accountLinksLoaded) return;
    setState(() {
      _accountLinksLoading = true;
      _accountLinksError = null;
    });

    final repository = locator<OnlineIdRepository>();
    final candidateResult = await repository.fetchAccountLinks();
    final linkedResult = _isEdit
        ? await repository.fetchLinkedAccounts(_loginIdCtrl.text.trim())
        : null;
    if (!mounted) return;

    String? error;
    List<AccountLinkModel> candidates = const [];
    List<AccountLinkModel> existing = const [];
    candidateResult.fold(
      (value) => error = value,
      (value) => candidates = value,
    );
    linkedResult?.fold((value) => error ??= value, (value) => existing = value);

    setState(() {
      _accountLinks
        ..clear()
        ..addAll(candidates);
      _existingAccountLinks
        ..clear()
        ..addAll(existing);
      _accountLinksLoading = false;
      _accountLinksError = error;
      _accountLinksLoaded = error == null;
      _prefillSalesBranch();
    });
  }

  /// Shows the saved Sales/Branch as "id - name", like the old edit form.
  void _prefillSalesBranch() {
    final salesId = widget.user?.salesId ?? '';
    if (salesId.isEmpty || _salesBranchCtrl.text != salesId) return;
    final match = _searchOptions.where((option) => option.id == salesId);
    if (match.isNotEmpty) _salesBranchCtrl.text = match.first.label;
  }

  /// Sales use the staff id, Branch / CS Branch the branch code.
  List<_SearchOption> get _searchOptions {
    final seen = <String>{};
    final options = <_SearchOption>[];
    for (final account in _accountLinks) {
      final id = _isSales ? account.staffId : account.branch;
      if (id.isEmpty || !seen.add(id)) continue;
      options.add(_SearchOption(id, account.name));
    }
    return options;
  }

  String get _salesBranchName => _isSales ? 'Sales' : 'Branch';

  String get _salesId =>
      _isSales || _isBranch ? _salesBranchCtrl.text.split(' - ')[0].trim() : '';

  String? _validateSalesBranch(String? value) {
    if (!_isSales && !_isBranch) return null;
    final text = value ?? '';
    if (text.isEmpty) return '$_salesBranchName is required';
    final id = text.split(' - ')[0].trim();
    if (!_searchOptions.any((option) => option.id == id)) {
      return '$_salesBranchName not found';
    }
    return null;
  }

  List<AccountLinkModel> get _filteredAccountLinks {
    final query = _accountSearch.trim().toLowerCase();
    return _accountLinks
        .where((account) {
          if (_selectedAccountLinks.any(
            (item) => item.custId == account.custId,
          )) {
            return false;
          }
          if (_existingAccountLinks.any(
            (item) => item.custId == account.custId,
          )) {
            return false;
          }
          return query.isEmpty ||
              account.custId.toLowerCase().contains(query) ||
              account.name.toLowerCase().contains(query);
        })
        .take(30)
        .toList();
  }

  void _selectAccount(AccountLinkModel account) {
    if (_selectedAccountLinks.any((item) => item.custId == account.custId)) {
      return;
    }
    setState(() {
      _selectedAccountLinks.add(account);
      _accountSearchCtrl.clear();
      _accountSearch = '';
    });
  }

  /// Birth date: from 80 years ago until today, like the old picker.
  Future<void> _selectBirthDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = DateTime(now.year - 80, now.month, now.day);
    final picked = await _pickDate(_birthDate, first, today);
    if (picked == null) return;
    setState(() {
      _birthDate = picked;
      _birthDateCtrl.text = AppDateFormatter.toPickerText(picked);
    });
  }

  /// Expired date: from today until the start of year +3, like the old picker.
  Future<void> _selectExpiredDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await _pickDate(_expiredDate, today, DateTime(now.year + 3));
    if (picked == null) return;
    setState(() {
      _expiredDate = picked;
      _expiredDateCtrl.text = AppDateFormatter.toPickerText(picked);
    });
  }

  Future<DateTime?> _pickDate(
    DateTime? current,
    DateTime first,
    DateTime last,
  ) {
    var initial = current ?? DateTime.now();
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
  }

  void _onLoginTypeChanged(int? value) {
    setState(() {
      _loginType = value ?? 0;
      // Only a Demo account can have an expiry date.
      _neverExpired = _loginType != 0;
      if (_neverExpired) {
        _expiredDate = null;
        _expiredDateCtrl.clear();
      }
      _salesBranchCtrl.clear();
      if (_loginType != 1) {
        _selectedAccountLinks.clear();
        _unlinkedAccountLinks.clear();
        _accountSearchCtrl.clear();
        _accountSearch = '';
      }
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _autovalidateMode = AutovalidateMode.always);
      return;
    }
    if (!await confirmOnlineIdSubmit(context)) return;
    if (!mounted) return;

    var permissions = 0;
    if (_viewOnly) permissions += 1;
    if (_syariah) permissions += 2;
    if (_delayed) permissions += 4;
    if (_vip) permissions += 8;
    if (_research) permissions += 16;
    if (_announcement) permissions += 32;

    final params = SaveOnlineUserParams(
      isEdit: _isEdit,
      loginId: _loginIdCtrl.text.trim(),
      loginType: _loginType,
      email: _emailCtrl.text.trim(),
      handphoneNo: _handphoneCtrl.text,
      permissions: permissions,
      loginStatus: widget.user?.status ?? 1,
      salesId: _salesId,
      birthDate: _birthDate,
      accountExpired: _loginType == 0 && !_neverExpired ? _expiredDate : null,
      linkAccountIds: _selectedAccountLinks
          .map((account) => account.custId)
          .toList(),
      unlinkAccountIds: _unlinkedAccountLinks
          .map((account) => account.custId)
          .toList(),
    );

    context.read<OnlineIdBloc>().add(
      _isEdit ? EditOnlineId(params) : AddOnlineId(params),
    );
  }

  void _onResult(BuildContext context, OnlineIdState state) {
    if (state.actionStatus == OnlineIdActionStatus.success) {
      // onSaved may close the parent dialog too, so report on the root.
      final rootContext = Navigator.of(
        widget.parentContext,
        rootNavigator: true,
      ).context;
      Navigator.of(context).pop();
      widget.onSaved?.call();
      showOnlineIdActionResult(rootContext, state);
    } else {
      showOnlineIdActionResult(context, state);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBgColor = isDark
        ? AppColors.systemGroupedBackgroundDark
        : AppColors.white;
    final textColor = isDark ? Colors.white : AppColors.black;

    return BlocConsumer<OnlineIdBloc, OnlineIdState>(
      listenWhen: (previous, current) =>
          current.action == _action &&
          previous.actionStatus == OnlineIdActionStatus.inProgress &&
          current.actionStatus != OnlineIdActionStatus.inProgress,
      listener: _onResult,
      buildWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus,
      builder: (context, state) => _buildDialog(
        isDark,
        dialogBgColor,
        textColor,
        isSubmitting: state.isActionInProgress && state.action == _action,
      ),
    );
  }

  Widget _buildDialog(
    bool isDark,
    Color dialogBgColor,
    Color textColor, {
    required bool isSubmitting,
  }) {
    return Dialog(
      backgroundColor: dialogBgColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 650,
        padding: const EdgeInsets.all(28.0),
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isEdit ? 'Edit Online User' : 'Create Online User',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    InkWell(
                      onTap: isSubmitting ? null : () => Navigator.pop(context),
                      child: const Icon(
                        Icons.close,
                        color: AppColors.destructiveRedDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                _buildFormRow(
                  'Login Id',
                  textColor,
                  _buildTextField(
                    controller: _loginIdCtrl,
                    hint: 'Insert Login Id',
                    enabled: !_isEdit,
                    isDark: isDark,
                    validator: (val) =>
                        AppValidators.regularText(val, 'Login Id'),
                  ),
                ),
                _buildFormRow('Login Type', textColor, _buildDropdown(isDark)),
                if (_isSales || _isBranch)
                  _buildFormRow(
                    _salesBranchName,
                    textColor,
                    _buildSalesBranchField(isDark, textColor),
                  ),
                _buildFormRow(
                  'Email',
                  textColor,
                  _buildTextField(
                    controller: _emailCtrl,
                    hint: 'Insert Email',
                    isDark: isDark,
                    validator: AppValidators.email,
                  ),
                ),
                _buildFormRow(
                  'Retype Email',
                  textColor,
                  _buildTextField(
                    controller: _retypeEmailCtrl,
                    hint: 'Retype Email',
                    isDark: isDark,
                    validator: (val) =>
                        AppValidators.retypeEmail(val, _emailCtrl.text),
                  ),
                ),
                _buildFormRow(
                  'Handphone No',
                  textColor,
                  _buildTextField(
                    controller: _handphoneCtrl,
                    hint: 'Handphone No',
                    isDark: isDark,
                    keyboardType: TextInputType.phone,
                    validator: AppValidators.handphoneNo,
                  ),
                ),
                _buildFormRow(
                  'Birth Date',
                  textColor,
                  _buildTextField(
                    controller: _birthDateCtrl,
                    hint: 'Insert Birth Date',
                    readOnly: true,
                    isDark: isDark,
                    onTap: _selectBirthDate,
                    validator: (_) =>
                        _birthDate == null ? 'Birth date is required' : null,
                  ),
                ),
                _buildFormRow(
                  'Expired Date',
                  textColor,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                        controller: _expiredDateCtrl,
                        hint: 'Insert Expired Date',
                        readOnly: true,
                        enabled: _loginType == 0 && !_neverExpired,
                        isDark: isDark,
                        onTap: _selectExpiredDate,
                        validator: (_) =>
                            _loginType == 0 &&
                                !_neverExpired &&
                                _expiredDate == null
                            ? 'Please select an expiration date'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      _buildCheckboxRow(
                        'Never Expired',
                        _neverExpired,
                        textColor,
                        // Only a Demo account can change it, like the old app.
                        _loginType == 0
                            ? (val) {
                                setState(() {
                                  _neverExpired = val!;
                                  if (_neverExpired) {
                                    _expiredDate = null;
                                    _expiredDateCtrl.clear();
                                  }
                                });
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
                _buildFormRow(
                  'Permissions',
                  textColor,
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildCheckboxRow(
                              'View Only',
                              _viewOnly,
                              textColor,
                              (val) => setState(() => _viewOnly = val!),
                            ),
                          ),
                          Expanded(
                            child: _buildCheckboxRow(
                              'Syariah',
                              _syariah,
                              textColor,
                              (val) => setState(() => _syariah = val!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildCheckboxRow(
                              'Delayed',
                              _delayed,
                              textColor,
                              (val) => setState(() => _delayed = val!),
                            ),
                          ),
                          Expanded(
                            child: _buildCheckboxRow(
                              'VIP',
                              _vip,
                              textColor,
                              (val) => setState(() => _vip = val!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildCheckboxRow(
                              'Research',
                              _research,
                              textColor,
                              (val) => setState(() => _research = val!),
                            ),
                          ),
                          Expanded(
                            child: _buildCheckboxRow(
                              'Announcement',
                              _announcement,
                              textColor,
                              (val) => setState(() => _announcement = val!),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_loginType == 1) ...[
                  const SizedBox(height: 4),
                  _buildNewLinkedAccount(isDark, textColor),
                ],
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: isSubmitting
                          ? null
                          : WLog.logged(LogId.btnOnlineFormClose, () => Navigator.pop(context)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textColor,
                        side: BorderSide(
                          color: isDark
                              ? AppColors.separatorDark
                              : AppColors.lighterGrey,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: const Text('Close'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : WLog.logged(LogId.btnOnlineFormSubmit, _submit),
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
                      child: isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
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
      ),
    );
  }

  Widget _buildSalesBranchField(bool isDark, Color textColor) {
    final borderColor = isDark
        ? AppColors.separatorDark
        : AppColors.lighterGrey;
    if (_accountLinksLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: LinearProgressIndicator(minHeight: 2),
      );
    }
    if (_accountLinksError != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              _accountLinksError!,
              style: const TextStyle(
                color: AppColors.destructiveRedDark,
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed: _loadAccountLinks,
            child: const Text('Try Again'),
          ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => AppSuggestionField<_SearchOption>(
        key: ValueKey(_isSales),
        controller: _salesBranchCtrl,
        focusNode: _salesBranchFocus,
        fontSize: 13,
        optionsMaxWidth: constraints.maxWidth,
        options: (query) {
          final text = query.trim().toLowerCase();
          return _searchOptions
              .where((option) => option.label.toLowerCase().contains(text))
              .take(50);
        },
        optionLabel: (option) => option.label,
        onSelected: (_) {},
        validator: _validateSalesBranch,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Insert $_salesBranchName',
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
          filled: true,
          fillColor: isDark
              ? AppColors.systemBackgroundDark
              : AppColors.backgroundLight,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderSide: BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: borderColor),
          ),
          errorStyle: const TextStyle(
            color: AppColors.destructiveRedDark,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildNewLinkedAccount(bool isDark, Color textColor) {
    final borderColor = isDark
        ? AppColors.separatorDark
        : AppColors.lighterGrey;
    final panelColor = isDark
        ? AppColors.systemBackgroundDark
        : AppColors.backgroundLight;

    return Container(
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: ExpansionTile(
        onExpansionChanged: (expanded) {
          if (expanded) _loadAccountLinks();
        },
        iconColor: AppColors.primaryColor,
        collapsedIconColor: textColor,
        title: Text(
          'New Linked Account',
          style: TextStyle(
            color: textColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (_accountLinksLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else if (_accountLinksError != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Text(
                    _accountLinksError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.destructiveRedDark,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _loadAccountLinks,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            )
          else ...[
            TextField(
              controller: _accountSearchCtrl,
              onChanged: (value) => setState(() => _accountSearch = value),
              style: TextStyle(color: textColor, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search Account ID or name',
                hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
            ),
            if (_accountSearch.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(maxHeight: 180),
                decoration: BoxDecoration(
                  border: Border.all(color: borderColor),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: _filteredAccountLinks.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: Text(
                            'Account not found',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: _filteredAccountLinks.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: borderColor),
                        itemBuilder: (context, index) {
                          final account = _filteredAccountLinks[index];
                          return ListTile(
                            dense: true,
                            title: Text(
                              account.custId,
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            subtitle: Text(
                              account.name,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.add_circle_outline,
                              color: AppColors.primaryColor,
                              size: 20,
                            ),
                            onTap: () => _selectAccount(account),
                          );
                        },
                      ),
              ),
            ],
            if (_isEdit &&
                _existingAccountLinks.any(
                  (account) => !_unlinkedAccountLinks.any(
                    (item) => item.custId == account.custId,
                  ),
                )) ...[
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Currently Linked Accounts',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ..._existingAccountLinks
                  .where(
                    (account) => !_unlinkedAccountLinks.any(
                      (item) => item.custId == account.custId,
                    ),
                  )
                  .map(
                    (account) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        account.custId,
                        style: TextStyle(color: textColor, fontSize: 12),
                      ),
                      subtitle: Text(
                        account.name,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      trailing: TextButton.icon(
                        onPressed: WLog.logged(
                          LogId.btnOnlineFormUnlink,
                          () => setState(() => _unlinkedAccountLinks.add(account)),
                        ),
                        icon: const Icon(Icons.link_off, size: 17),
                        label: const Text('Unlink'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.destructiveRedDark,
                        ),
                      ),
                    ),
                  ),
            ],
            if (_unlinkedAccountLinks.isNotEmpty) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Accounts to Unlink (${_unlinkedAccountLinks.length})',
                  style: const TextStyle(
                    color: AppColors.destructiveRedDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ..._unlinkedAccountLinks.map(
                (account) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    account.custId,
                    style: TextStyle(color: textColor, fontSize: 12),
                  ),
                  subtitle: Text(
                    account.name,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  trailing: TextButton.icon(
                    onPressed: WLog.logged(
                      LogId.btnOnlineFormResetUnlink,
                      () => setState(() => _unlinkedAccountLinks.remove(account)),
                    ),
                    icon: const Icon(Icons.undo, size: 17),
                    label: const Text('Cancel'),
                  ),
                ),
              ),
            ],
            if (_selectedAccountLinks.isNotEmpty) ...[
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _isEdit
                      ? 'New Accounts (${_selectedAccountLinks.length})'
                      : 'Selected accounts (${_selectedAccountLinks.length})',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              ..._selectedAccountLinks.map(
                (account) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    account.custId,
                    style: TextStyle(color: textColor, fontSize: 12),
                  ),
                  subtitle: Text(
                    account.name,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  trailing: IconButton(
                    tooltip: 'Remove account',
                    onPressed: WLog.logged(
                      LogId.btnOnlineFormRemoveAccount,
                      () => setState(() => _selectedAccountLinks.remove(account)),
                    ),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.destructiveRedDark,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildFormRow(String label, Color textColor, Widget content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: SizedBox(
              width: 140,
              child: Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required bool isDark,
    bool enabled = true,
    bool readOnly = false,
    VoidCallback? onTap,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
    TextInputType? keyboardType,
    int? maxLength,
  }) {
    final bgColor = isDark
        ? AppColors.systemBackgroundDark
        : AppColors.backgroundLight;
    final disabledBgColor = isDark
        ? AppColors.separatorDark.withValues(alpha: 0.3)
        : AppColors.lighterGrey.withValues(alpha: 0.5);
    final borderColor = isDark
        ? AppColors.separatorDark
        : AppColors.lighterGrey;
    final textColor = isDark ? Colors.white : AppColors.black;

    return Container(
      decoration: BoxDecoration(
        color: enabled ? bgColor : disabledBgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        readOnly: readOnly,
        onTap: onTap,
        validator: validator,
        inputFormatters: inputFormatters,
        keyboardType: keyboardType,
        maxLength: maxLength,
        style: TextStyle(color: textColor, fontSize: 13),
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          counterText: '',
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderSide: BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: borderColor),
          ),
          disabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: borderColor),
          ),
          errorStyle: const TextStyle(
            color: AppColors.destructiveRedDark,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(bool isDark) {
    final bgColor = isDark
        ? AppColors.systemBackgroundDark
        : AppColors.backgroundLight;
    final borderColor = isDark
        ? AppColors.separatorDark
        : AppColors.lighterGrey;
    final textColor = isDark ? Colors.white : AppColors.black;
    final dropdownBgColor = isDark
        ? AppColors.systemGroupedBackgroundDark
        : AppColors.white;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _loginType,
          isExpanded: true,
          dropdownColor: dropdownBgColor,
          icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
          style: TextStyle(color: textColor, fontSize: 13),
          // A demo-only CS can only pick Demo, for add and edit.
          onChanged: widget.demoOnly ? null : _onLoginTypeChanged,
          items: widget.demoOnly
              ? const [DropdownMenuItem(value: 0, child: Text("Demo Account"))]
              : const [
                  DropdownMenuItem(value: 0, child: Text("Demo Account")),
                  DropdownMenuItem(value: 1, child: Text("Client")),
                  DropdownMenuItem(value: 2, child: Text("Sales")),
                  DropdownMenuItem(value: 3, child: Text("Branch")),
                  DropdownMenuItem(
                    value: 4,
                    child: Text("CS View All Account"),
                  ),
                  DropdownMenuItem(value: 5, child: Text("CS Branch")),
                ],
        ),
      ),
    );
  }

  Widget _buildCheckboxRow(
    String label,
    bool value,
    Color textColor,
    ValueChanged<bool?>? onChanged,
  ) {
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
            checkColor: Colors.white,
            side: const BorderSide(color: Colors.grey),
          ),
        ),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(color: textColor, fontSize: 13)),
      ],
    );
  }
}
