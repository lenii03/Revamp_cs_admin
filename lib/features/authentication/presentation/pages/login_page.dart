import 'dart:async';

import 'package:el_csadmin/app_config/app_config.dart';
import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:el_csadmin/features/updater/presentation/widgets/update_login_notice.dart';
import 'package:el_csadmin/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/network/server_config.dart';
import '../../../../data/local/app_preferences_store.dart';
import '../../../../core/theme/src/app_colors.dart';
import '../../../../core/window_manager/windows_manage_helper.dart';
import '../../../../shared/widgets/app_dialog_button.dart';
import '../../../../shared/widgets/app_notice_dialog.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../../../shared/widgets/app_drag_to_move_area.dart';
import '../../../../shared/widgets/app_window_controls.dart';
import '../../../../shared/widgets/app_window_resize_frame.dart';
import '../../../../shared/widgets/layout/main_layout.dart';
import '../../../../shared/widgets/server_config_dialog.dart';
import '../bloc/authentication_bloc.dart';
import '../bloc/authentication_event.dart';
import '../bloc/authentication_state.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.preferencesStore});

  final AppPreferencesStore? preferencesStore;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final TextEditingController _resetPasswordController =
      TextEditingController();

  bool _rememberMe = false;
  String _appVersion = '';
  String _activeServerUrl = '';

  @override
  void initState() {
    super.initState();
    _loadRememberedLoginId();
    _loadSavedConfig();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WindowsManageHelper.setLoginWindow();
    });
  }

  AppPreferencesStore get _preferencesStore =>
      widget.preferencesStore ?? locator<AppPreferencesStore>();

  void _loadRememberedLoginId() {
    final loginId = _preferencesStore.rememberedLoginId;
    if (loginId.isEmpty) return;
    _rememberMe = true;
    _usernameController.text = loginId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _passwordFocus.requestFocus();
    });
  }

  Future<void> _saveRememberedLoginId() async {
    if (_rememberMe) {
      await _preferencesStore.setRememberedLoginId(
        _usernameController.text.trim(),
      );
    } else {
      await _preferencesStore.clearRememberedLoginId();
    }
  }

  Future<void> _loadSavedConfig() async {
    String appVersion = 'Unavailable';
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      appVersion = packageInfo.version;
    } catch (_) {}
    final savedBaseUrl = await ServerConfig.getBaseUrl();
    if (!mounted) return;
    setState(() {
      _appVersion = appVersion;
      _activeServerUrl = savedBaseUrl.replaceFirst(RegExp(r'/$'), '');
    });
    if (savedBaseUrl.isNotEmpty) {
      locator<DioClient>().setBaseUrl(savedBaseUrl);
    } else {
      await _showIpConfigDialog();
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _resetPasswordController.dispose();
    super.dispose();
  }

  void _submitLogin() {
    if (_activeServerUrl.isEmpty) {
      _showIpConfigDialog();
      return;
    }
    if (context.read<AuthenticationBloc>().state is AuthLoading) return;

    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.errorRed,
          content: Text('Username and password are required.'),
        ),
      );
      return;
    }

    context.read<AuthenticationBloc>().add(
      LoginSubmitted(username: username, password: password),
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    if (_activeServerUrl.isEmpty) {
      await _showIpConfigDialog();
      return;
    }
    _resetPasswordController.text = _usernameController.text.trim();

    final formKey = GlobalKey<FormState>();
    final authBloc = context.read<AuthenticationBloc>();
    final pageContext = context;

    await showDialog<void>(
      context: context,

      barrierDismissible: false,
      builder: (dialogContext) => BlocProvider.value(
        value: authBloc,
        child: BlocConsumer<AuthenticationBloc, AuthenticationState>(
          // A popup like the other results, so the CS cannot miss it (a
          // snackbar was hidden behind this dialog when the reset failed).
          listener: (context, state) {
            if (state is ForgotPasswordFailure) {
              showDialog<void>(
                context: dialogContext,
                builder: (_) => AppNoticeDialog(
                  title: 'Reset Password Failed',
                  message: state.errorMessage,
                  type: AppNoticeType.error,
                ),
              );
            } else if (state is ForgotPasswordSuccess) {
              Navigator.pop(dialogContext);
              if (!pageContext.mounted) return;
              showDialog<void>(
                context: pageContext,
                builder: (_) => AppNoticeDialog(
                  title: 'Reset Password Success',
                  message: state.message.isEmpty
                      ? 'Password reset request completed successfully.'
                      : state.message,
                  type: AppNoticeType.success,
                ),
              );
            }
          },
          builder: (context, state) {
            final isSubmitting = state is ForgotPasswordLoading;
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final dialogColor = isDark
                ? AppColors.cardDark
                : AppColors.systemGroupedBackgroundLight;
            final textColor = isDark
                ? AppColors.textWhite
                : AppColors.textColorLight;
            final secondaryColor = isDark
                ? AppColors.textGrey
                : AppColors.secondaryTextColorLight;
            final inputColor = isDark
                ? AppColors.backgroundDark
                : Theme.of(context).colorScheme.surfaceContainer;
            final borderColor = isDark
                ? AppColors.textGrey.withValues(alpha: 0.2)
                : AppColors.separatorLight;

            return Dialog(
              backgroundColor: dialogColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: borderColor,
                  width: 1,
                ),
              ),
              child: Container(
                width: 420,
                padding: const EdgeInsets.all(32),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withValues(
                                alpha: 0.1,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.lock_reset_rounded,
                              color: Theme.of(context).colorScheme.primary,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              'Reset Password',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      Text(
                        'Enter your username. A new password will be sent to the email address registered to your account.',
                        style: TextStyle(
                          color: secondaryColor,
                          fontSize: 14,
                          height: 1.5,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                      const SizedBox(height: 32),

                      Text(
                        "USERNAME",
                        style: TextStyle(
                          color: secondaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Input Field
                      TextFormField(
                        controller: _resetPasswordController,
                        autofocus: true,
                        enabled: !isSubmitting,
                        textInputAction: TextInputAction.done,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: "username",
                          hintStyle: TextStyle(
                            color: secondaryColor.withValues(alpha: 0.65),
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.person_outline,
                            color: secondaryColor,
                            size: 20,
                          ),
                          filled: true,
                          fillColor: inputColor,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: Theme.of(context).colorScheme.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Username is required'
                            : null,
                        onFieldSubmitted: (_) => _resetPassword(
                          context,
                          formKey,
                          _resetPasswordController,
                        ),
                      ),
                      const SizedBox(height: 32),
                      AppDialogActions(
                        alignment: MainAxisAlignment.end,
                        children: [
                          AppDialogButton(
                            label: 'Cancel',
                            type: AppDialogButtonType.secondary,
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.pop(dialogContext),
                          ),
                          AppDialogButton(
                            label: 'Send Request',
                            loading: isSubmitting,
                            onPressed: () => _resetPassword(
                              context,
                              formKey,
                              _resetPasswordController,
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
        ),
      ),
    );
  }

  /// Asks first, like the old CS Admin.
  Future<void> _resetPassword(
    BuildContext context,
    GlobalKey<FormState> formKey,
    TextEditingController controller,
  ) async {
    WLog.click(LogId.btnLoginResetConfig);
    if (formKey.currentState?.validate() != true) return;
    final bloc = context.read<AuthenticationBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const AppConfirmationDialog(
        title: 'Confirmation',
        message: 'This action will reset your password, continue?',
        confirmLabel: 'Yes',
        cancelLabel: 'No',
        autofocusConfirm: true,
      ),
    );
    if (confirmed != true) return;
    bloc.add(ForgotPasswordSubmitted(loginId: controller.text.trim()));
  }

  Future<void> _showIpConfigDialog() async {
    final saved = await ServerConfigDialog.show(context);
    if (!mounted) return;
    if (saved == true) {
      final newBaseUrl = await ServerConfig.getBaseUrl();
      final newAppcastUri = await ServerConfig.getAppcastUri();
      if (!mounted) return;
      setState(() {
        _activeServerUrl = newBaseUrl.replaceFirst(RegExp(r'/$'), '');
      });
      unawaited(context.read<UpdateCubit>().changeFeed(newAppcastUri));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.successGreen,
          content: Text("Server configuration saved successfully."),
        ),
      );
    }
  }

  Future<void> _refreshActiveServerUrl() async {
    final savedBaseUrl = await ServerConfig.getBaseUrl();
    if (!mounted) return;
    setState(() {
      _activeServerUrl = savedBaseUrl.replaceFirst(RegExp(r'/$'), '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? AppColors.textWhite : AppColors.textColorLight;
    final secondaryColor = isDark
        ? AppColors.textGrey
        : AppColors.secondaryTextColorLight;
    final borderColor = isDark
        ? AppColors.textGrey.withValues(alpha: 0.5)
        : AppColors.separatorLight;

    return BlocListener<UpdateCubit, UpdateState>(
      listenWhen: (p, c) => p.blocksApp && !c.blocksApp,
      listener: (_, _) => _refreshActiveServerUrl(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
      body: ClipRRect(
        borderRadius: BorderRadius.circular(
          AppWindowResizeFrame.cornerRadiusOf(context, 20),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: isDark
                        ? const [
                            Color(0xFF07131B),
                            Color(0xFF0A1721),
                            Color(0xFF101D2A),
                          ]
                        : const [
                            Color(0xFFF8FAFC),
                            Color(0xFFF1F5F9),
                            Color(0xFFEAF4F8),
                          ],
                    stops: [0, 0.48, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 8,
              height: 170,
              child: IgnorePointer(
                child: Opacity(
                  opacity: isDark ? 0.13 : 0.06,
                  child: Lottie.asset(
                    'assets/animations/moving_wave.json',
                    fit: BoxFit.fill,
                    alignment: Alignment.bottomCenter,
                    repeat: true,
                    animate: !MediaQuery.disableAnimationsOf(context),
                  ),
                ),
              ),
            ),
            // Drag the window from anywhere on the page (fields and
            // buttons keep working).
            AppDragToMoveArea(
              maximizeOnDoubleTap: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 760;
                  final shortWindow = constraints.maxHeight < 520;
                  return Row(
                    children: [
                      if (!compact)
                        Expanded(
                          flex: 1,
                          // The logo sits in the corner without taking layout space,
                          // so the illustration is centred on the full window height.
                          child: Stack(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(36.0),
                                child: Center(
                                  child: FractionallySizedBox(
                                    widthFactor: 0.94,
                                    heightFactor: 0.94,
                                    child: Image.asset(
                                      AppConfig.imageLoginIllustration,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 0,
                                left: 0,
                                child: Container(
                                  width: 150,
                                  height: 86,
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    10,
                                    16,
                                    12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: const BorderRadius.only(
                                      bottomRight: Radius.circular(24),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.2,
                                        ),
                                        blurRadius: 22,
                                        offset: const Offset(6, 8),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Powered by',
                                        style: TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 8,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Expanded(
                                        child: Image.asset(
                                          AppConfig.imageCompanyLogo,
                                          width: double.infinity,
                                          fit: BoxFit.contain,
                                          alignment: Alignment.centerLeft,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      Expanded(
                        flex: 1,
                        child: Container(
                          color: Colors.transparent,
                          padding: EdgeInsets.fromLTRB(
                            compact ? 24 : 36,
                            shortWindow ? 16 : 36,
                            compact ? 24 : 36,
                            shortWindow ? 16 : 36,
                          ),
                          child: Column(
                            children: [
                              // Reserve the custom title-bar controls area on
                              // the short 800 x 460 login window.
                              if (shortWindow) const SizedBox(height: 20),
                              Align(
                                alignment: Alignment.topRight,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: titleColor,
                                    side: BorderSide(color: borderColor),
                                  ),
                                  onPressed: WLog.logged(LogId.btnLoginConfig, _showIpConfigDialog),
                                  icon: const Icon(
                                    Icons.settings_ethernet,
                                    size: 18,
                                  ),
                                  label: const Text("Server Settings"),
                                ),
                              ),

                              const Spacer(),
                              SizedBox(
                                width: 320,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppConfig.loginTitle,
                                      style: TextStyle(
                                        color: titleColor,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      AppConfig.loginSubtitle,
                                      style: TextStyle(
                                        color: secondaryColor,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 20),

                                    Text(
                                      "USERNAME",
                                      style: TextStyle(
                                        color: secondaryColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    CustomTextField(
                                      hintText: "Username",
                                      controller: _usernameController,
                                      prefixIcon: Icons.person_outline,
                                      focusNode: _usernameFocus,
                                      autofocus: true,
                                      textInputAction: TextInputAction.next,
                                      onSubmitted: (_) =>
                                          _passwordFocus.requestFocus(),
                                    ),
                                    const SizedBox(height: 18),

                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "PASSWORD",
                                          style: TextStyle(
                                            color: secondaryColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    CustomTextField(
                                      hintText: "••••••••",
                                      controller: _passwordController,
                                      isPassword: true,
                                      prefixIcon: Icons.lock_outline,
                                      focusNode: _passwordFocus,
                                      maxLength: 64,
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (_) => _submitLogin(),
                                    ),
                                    const SizedBox(height: 16),

                                    // One row, so the Login button keeps its
                                    // distance from the footer on the short
                                    // login window.
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SizedBox(
                                              height: 24,
                                              width: 24,
                                              child: Checkbox(
                                                value: _rememberMe,
                                                activeColor:
                                                    Theme.of(context).colorScheme.primary,
                                                checkColor:
                                                    Theme.of(context).colorScheme.onPrimary,
                                                side: BorderSide(color: secondaryColor),
                                                onChanged: (value) {
                                                  setState(() {
                                                    _rememberMe = value ?? false;
                                                  });
                                                },
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              "Remember me",
                                              style: TextStyle(
                                                color: secondaryColor,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Flexible(
                                          child: TextButton(
                                            style: TextButton.styleFrom(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 6,
                                              ),
                                              minimumSize: const Size(0, 32),
                                              tapTargetSize:
                                                  MaterialTapTargetSize.shrinkWrap,
                                            ),
                                            onPressed: _showForgotPasswordDialog,
                                            child: Text(
                                              "Forgot Password? Reset here.",
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Theme.of(context).colorScheme.primary,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    BlocConsumer<
                                      AuthenticationBloc,
                                      AuthenticationState
                                    >(
                                      listener: (context, state) {
                                        if (state is AuthFailure) {
                                          ScaffoldMessenger.of(context)
                                            ..hideCurrentSnackBar()
                                            ..showSnackBar(
                                              SnackBar(
                                                backgroundColor:
                                                    AppColors.errorRed,
                                                content: Text(
                                                  state.message,
                                                  style: const TextStyle(
                                                    color: AppColors.textWhite,
                                                  ),
                                                ),
                                              ),
                                            );
                                        } else if (state is AuthSuccess) {
                                          _saveRememberedLoginId();
                                          Navigator.pushReplacement(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const MainLayout(),
                                            ),
                                          );
                                        }
                                      },
                                      builder: (context, state) {
                                        return CustomButton(
                                          text: "Login",
                                          isLoading: state is AuthLoading,
                                          onPressed: () {
                                            WLog.click(LogId.btnLogin);
                                            _submitLogin();
                                          },
                                        );
                                      },
                                    ),
                                    // Like OLT: a newer version is shown here.
                                    const UpdateLoginNotice(),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              // Keep clear of the version / active host footer.
                              SizedBox(height: shortWindow ? 18 : 34),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 10,
              child: Center(
                child: Text(
                  '${AppConfig.appName} ${_appVersion.isEmpty ? '' : 'v$_appVersion'}  •  '
                  'Active Host ${_activeServerUrl.isEmpty ? 'Not configured' : _activeServerUrl}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
            const Positioned(
              top: 0,
              left: 0,
              right: 180,
              height: 28,
              child: AppDragToMoveArea(child: SizedBox.expand()),
            ),
            const Positioned(
              top: 0,
              right: 0,
              child: AppWindowControls(showMaximize: false),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
