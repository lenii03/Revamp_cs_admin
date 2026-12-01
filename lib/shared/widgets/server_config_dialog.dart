import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/material.dart';
import '../../core/network/server_config.dart';
import '../../core/theme/src/app_colors.dart';
import '../../data/remote/dio_client.dart';
import '../../injector.dart';
import 'app_dialog_button.dart';
import 'app_drag_to_move_area.dart';
import 'custom_text_field.dart';

class ServerConfigDialog extends StatefulWidget {
  final bool isDismissible;

  const ServerConfigDialog({super.key, this.isDismissible = true});

  /// Cannot be cancelled while no server address is saved yet.
  static Future<bool?> show(
    BuildContext context, {
    bool isDismissible = true,
  }) async {
    final hasSavedServer = (await ServerConfig.getBaseUrl()).isNotEmpty;
    if (!context.mounted) return null;
    final canCancel = isDismissible && hasSavedServer;
    return showDialog<bool>(
      context: context,
      barrierDismissible: canCancel,
      builder: (context) => PopScope(
        canPop: canCancel,
        child: Stack(
          children: [
            ServerConfigDialog(isDismissible: canCancel),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 28,
              child: AppDragToMoveArea(child: SizedBox.expand()),
            ),
          ],
        ),
      ),
    );
  }

  @override
  State<ServerConfigDialog> createState() => _ServerConfigDialogState();
}

class _ServerConfigDialogState extends State<ServerConfigDialog> {
  final TextEditingController _addressController = TextEditingController();

  bool _isSecure = false;
  bool _isTesting = false;
  bool _isSaving = false;
  String? _statusMessage;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _addressController.addListener(_moveSchemeToSecureOption);
    _loadInitialConfig();
  }

  Future<void> _loadInitialConfig() async {
    final address = await ServerConfig.getAddressInput();
    final isSecure = await ServerConfig.isSecure();
    if (mounted) {
      setState(() {
        _addressController.text = address;
        _isSecure = isSecure;
      });
    }
  }

  void _moveSchemeToSecureOption() {
    final text = _addressController.text.trimLeft();
    final match = ServerAddress.schemePattern.firstMatch(text);
    if (match == null) return;
    setState(() => _isSecure = match.group(1)!.toLowerCase() == 'https');
    _addressController.text = text.substring(match.end);
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    final address = _addressController.text.trim();

    if (ServerAddress.parse(address).host.isEmpty) {
      setState(() {
        _statusMessage = "Server host cannot be empty.";
        _isSuccess = false;
      });
      return;
    }

    setState(() {
      _isTesting = true;
      _statusMessage = null;
    });

    final ok = await ServerConfig.checkConnection(
      address: address,
      secure: _isSecure,
    );

    if (!mounted) return;
    setState(() {
      _isTesting = false;
      _isSuccess = ok;
      _statusMessage = ok
          ? "Successfully connected to the server."
          : "Unable to connect to the server. Check the server host and port.";
    });
  }

  Future<void> _saveConfig() async {
    final address = _addressController.text.trim();

    if (ServerAddress.parse(address).host.isEmpty) {
      setState(() {
        _statusMessage = "Server host cannot be empty.";
        _isSuccess = false;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _statusMessage = null;
    });

    final ok = await ServerConfig.checkConnection(
      address: address,
      secure: _isSecure,
    );

    if (!mounted) return;

    if (!ok) {
      setState(() {
        _isSaving = false;
        _isSuccess = false;
        _statusMessage =
            "Unable to connect to the server. Make sure the server is running and check the server host and port.";
      });
      return;
    }

    await ServerConfig.saveServer(address, secure: _isSecure);
    final newBaseUrl = await ServerConfig.getBaseUrl();
    if (newBaseUrl.isNotEmpty) {
      locator<DioClient>().setBaseUrl(newBaseUrl);
    }

    if (!mounted) return;
    setState(() {
      _isSaving = false;
    });
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogColor = isDark
        ? const Color(0xFF0F1A24)
        : AppColors.systemGroupedBackgroundLight;
    final textColor = isDark ? AppColors.textWhite : AppColors.textColorLight;
    final secondaryColor = isDark
        ? AppColors.textGrey
        : AppColors.secondaryTextColorLight;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.1)
        : AppColors.separatorLight;

    return Dialog(
      backgroundColor: dialogColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: Container(
        width: 380,
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppDragToMoveArea(
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  "Server Configuration",
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Server Host & Port",
              style: TextStyle(
                color: secondaryColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            CustomTextField(
              hintText: "Example: 192.168.3.61:8080",
              controller: _addressController,
              prefixIcon: Icons.dns_outlined,
              maxLength: 253,
            ),
            const SizedBox(height: 16),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _isSecure = !_isSecure),
              child: Row(
                children: [
                  Checkbox(
                    value: _isSecure,
                    activeColor: AppColors.primaryColor,
                    onChanged: (value) =>
                        setState(() => _isSecure = value ?? false),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Use Secure Connection (HTTPS)",
                          style: TextStyle(
                            color: textColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          "Enable TLS / SSL encryption for API",
                          style: TextStyle(
                            color: secondaryColor,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _isSuccess
                        ? Icons.check_circle_outline
                        : Icons.error_outline_rounded,
                    color: _isSuccess
                        ? AppColors.successGreen
                        : AppColors.errorRed,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _statusMessage!,
                      style: TextStyle(
                        color: _isSuccess
                            ? AppColors.successGreen
                            : AppColors.errorRed,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            // Three buttons do not fit next to each other in this width.
            SizedBox(
              width: double.infinity,
              child: AppDialogButton(
                label: 'Test Connection',
                icon: Icons.wifi_find_rounded,
                type: AppDialogButtonType.secondary,
                loading: _isTesting,
                onPressed: _isSaving ? null : _testConnection,
              ),
            ),
            const SizedBox(height: AppDialogButton.gap),
            AppDialogActions(
              alignment: MainAxisAlignment.end,
              children: [
                if (widget.isDismissible)
                  AppDialogButton(
                    label: 'Cancel',
                    type: AppDialogButtonType.secondary,
                    onPressed: (_isTesting || _isSaving)
                        ? null
                        : () => Navigator.of(context).pop(false),
                  ),
                AppDialogButton(
                  label: 'Save',
                  loading: _isSaving,
                  onPressed: _isTesting
                      ? null
                      : WLog.logged(LogId.btnLoginConfirmConfig, _saveConfig),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
