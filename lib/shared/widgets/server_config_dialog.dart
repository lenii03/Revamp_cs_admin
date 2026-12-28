import 'package:el_csadmin/app_config/app_config.dart';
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
  static const String _customOptionValue = '__custom__';

  final TextEditingController _addressController = TextEditingController();

  late final List<BrandServerPreset> _presets;
  String _selectedServerValue = _customOptionValue;
  bool _isSecure = false;
  bool _isTesting = false;
  bool _isSaving = false;
  String? _statusMessage;
  bool _isSuccess = false;

  bool get _hasPresets => _presets.isNotEmpty;

  bool get _isCustomSelected =>
      !_hasPresets || _selectedServerValue == _customOptionValue;

  BrandServerPreset? get _selectedPreset {
    if (_isCustomSelected) return null;
    for (final preset in _presets) {
      if (preset.id == _selectedServerValue) return preset;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _presets = AppConfig.defaultServers;
    _addressController.addListener(_moveSchemeToSecureOption);
    _loadInitialConfig();
  }

  Future<void> _loadInitialConfig() async {
    final selectedPresetId = await ServerConfig.getSelectedPresetId();
    final address = await ServerConfig.getAddressInput();
    final isSecure = await ServerConfig.isSecure();
    if (!mounted) return;
    final matchesPreset =
        _hasPresets &&
        selectedPresetId != null &&
        _presets.any((preset) => preset.id == selectedPresetId);
    setState(() {
      if (matchesPreset) {
        _selectedServerValue = selectedPresetId;
        _addressController.text = '';
        _isSecure = false;
      } else {
        _selectedServerValue = _customOptionValue;
        _addressController.text = address;
        _isSecure = isSecure;
      }
    });
  }

  void _moveSchemeToSecureOption() {
    final text = _addressController.text.trimLeft();
    final match = ServerAddress.schemePattern.firstMatch(text);
    if (match == null) return;
    setState(() => _isSecure = match.group(1)!.toLowerCase() == 'https');
    _addressController.text = text.substring(match.end);
  }

  void _onServerOptionChanged(String? value) {
    if (value == null || value == _selectedServerValue) return;
    setState(() {
      _selectedServerValue = value;
      _statusMessage = null;
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    final preset = _selectedPreset;
    final address = preset != null
        ? preset.address
        : _addressController.text.trim();
    final secure = preset != null ? preset.isSecure : _isSecure;

    if (ServerAddress.parse(address, secure: secure).host.isEmpty) {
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
      secure: secure,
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
    final preset = _selectedPreset;
    final address = preset != null
        ? preset.address
        : _addressController.text.trim();
    final secure = preset != null ? preset.isSecure : _isSecure;

    if (ServerAddress.parse(address, secure: secure).host.isEmpty) {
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
      secure: secure,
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

    if (preset != null) {
      await ServerConfig.savePreset(preset);
    } else {
      await ServerConfig.saveServer(address, secure: secure);
    }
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
    final fieldFillColor = isDark
        ? const Color(0xFF152332)
        : const Color(0xFFF1F5F9);
    final busy = _isTesting || _isSaving;

    return Dialog(
      backgroundColor: dialogColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: Container(
        width: 520,
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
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
            const SizedBox(height: 14),
            if (_hasPresets) ...[
              Text(
                "Server",
                style: TextStyle(
                  color: secondaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              InputDecorator(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: fieldFillColor,
                  isDense: true,
                  prefixIcon: Icon(
                    Icons.dns_outlined,
                    size: 18,
                    color: secondaryColor,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    key: const ValueKey('server-config-dropdown'),
                    value: _selectedServerValue,
                    isExpanded: true,
                    isDense: true,
                    dropdownColor: dialogColor,
                    iconEnabledColor: secondaryColor,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    items: [
                      for (final preset in _presets)
                        DropdownMenuItem<String>(
                          value: preset.id,
                          child: Text(
                            preset.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      const DropdownMenuItem<String>(
                        value: _customOptionValue,
                        child: Text("Custom"),
                      ),
                    ],
                    onChanged: busy ? null : _onServerOptionChanged,
                  ),
                ),
              ),
              if (_isCustomSelected) const SizedBox(height: 12),
            ],
            if (_isCustomSelected) ...[
              Text(
                "Server Host & Port",
                style: TextStyle(
                  color: secondaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              CustomTextField(
                hintText: "Example: 192.168.3.61:8080",
                controller: _addressController,
                prefixIcon: Icons.dns_outlined,
                maxLength: 253,
              ),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _isSecure = !_isSecure),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Checkbox(
                        value: _isSecure,
                        activeColor: Theme.of(context).colorScheme.primary,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (value) =>
                            setState(() => _isSecure = value ?? false),
                      ),
                      const SizedBox(width: 8),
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
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 10),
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
            const SizedBox(height: 16),
            Row(
              children: [
                AppDialogButton(
                  label: 'Test Connection',
                  icon: Icons.wifi_find_rounded,
                  type: AppDialogButtonType.secondary,
                  loading: _isTesting,
                  onPressed: _isSaving ? null : _testConnection,
                ),
                const SizedBox(width: AppDialogButton.gap),
                const Spacer(),
                if (widget.isDismissible) ...[
                  AppDialogButton(
                    label: 'Cancel',
                    type: AppDialogButtonType.secondary,
                    onPressed: busy
                        ? null
                        : () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(width: AppDialogButton.gap),
                ],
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
