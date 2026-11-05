import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/src/app_colors.dart';

class ManageCsFormRow extends StatelessWidget {
  const ManageCsFormRow({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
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
          Expanded(child: child),
        ],
      ),
    );
  }
}

class ManageCsTextField extends StatelessWidget {
  const ManageCsTextField({
    super.key,
    required this.controller,
    this.focusNode,
    this.hint,
    this.isPassword = false,
    this.readOnly = false,
    this.autofocus = false,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? hint;
  final bool isPassword;
  final bool readOnly;
  final bool autofocus;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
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
        focusNode: focusNode,
        obscureText: isPassword,
        readOnly: readOnly,
        autofocus: autofocus,
        validator: validator,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onFieldSubmitted: onFieldSubmitted,
        style: TextStyle(color: textColor, fontSize: 13),
        textAlignVertical: TextAlignVertical.center,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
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
}

class ManageCsCheckbox extends StatelessWidget {
  const ManageCsCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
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
        Flexible(
          child: Text(label, style: TextStyle(color: textColor, fontSize: 13)),
        ),
      ],
    );
  }
}

class ManageCsDialogFrame extends StatelessWidget {
  const ManageCsDialogFrame({
    super.key,
    required this.title,
    required this.width,
    required this.child,
    required this.isSubmitting,
    required this.onSubmit,
  });

  final String title;
  final double width;
  final Widget child;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark
        ? AppColors.textColorDark
        : AppColors.textColorLight;
    final surfaceColor = isDark
        ? AppColors.systemGroupedBackgroundDark
        : AppColors.systemGroupedBackgroundLight;
    final separatorColor = isDark
        ? AppColors.separatorDark
        : AppColors.separatorLight;

    return Dialog(
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(28.0),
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
                    title,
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
                    onTap: isSubmitting ? null : () => Navigator.pop(context),
                    child: const Icon(
                      Icons.close,
                      color: AppColors.destructiveRedDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Flexible(child: SingleChildScrollView(child: child)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: isSubmitting
                      ? null
                      : WLog.logged(LogId.btnCsCloseDialog, () => Navigator.pop(context)),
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
                  onPressed: isSubmitting
                      ? null
                      : WLog.logged(LogId.btnCsSaveDialog, onSubmit),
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
              ],
            ),
          ],
        ),
      ),
    );
  }
}
