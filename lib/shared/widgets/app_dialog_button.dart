import 'package:flutter/material.dart';

import '../../core/theme/src/app_colors.dart';

/// Which action a popup button stands for.
enum AppDialogButtonType {
  /// The main action (Submit, Save, Yes, OK).
  primary,

  /// An action that removes or ends something (Delete, Log Out, Close app).
  destructive,

  /// Leaving without the action (Cancel, Close, No).
  secondary,
}

/// The one button for popup actions, so every popup looks the same in the
/// light and the dark theme: 40 high, at least 120 wide, corners of 8.
class AppDialogButton extends StatelessWidget {
  const AppDialogButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.type = AppDialogButtonType.primary,
    this.autofocus = false,
    this.focusNode,
    this.icon,
    this.loading = false,
  });

  static const height = 40.0;
  static const minWidth = 120.0;
  static const radius = 8.0;
  static const gap = 12.0;

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final AppDialogButtonType type;
  final bool autofocus;
  final FocusNode? focusNode;
  final IconData? icon;

  /// Shows a spinner instead of the label and ignores taps.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    const padding = EdgeInsets.symmetric(horizontal: 20);
    const size = Size(minWidth, height);
    const textStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);
    final pressed = loading ? null : onPressed;

    if (type == AppDialogButtonType.secondary) {
      final foreground =
          Theme.of(context).textTheme.bodyLarge?.color ??
          Theme.of(context).colorScheme.primary;
      return OutlinedButton(
        onPressed: pressed,
        autofocus: autofocus,
        focusNode: focusNode,
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          side: BorderSide(color: Theme.of(context).colorScheme.outline),
          minimumSize: size,
          maximumSize: const Size(double.infinity, height),
          padding: padding,
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: shape,
          textStyle: textStyle,
        ),
        child: _content(foreground),
      );
    }

    final isDestructive = type == AppDialogButtonType.destructive;
    final background = isDestructive
        ? AppColors.destructiveRedDark
        : Theme.of(context).colorScheme.primary;
    final foreground = isDestructive
        ? AppColors.textWhite
        : Theme.of(context).colorScheme.onPrimary;
    return ElevatedButton(
      onPressed: pressed,
      autofocus: autofocus,
      focusNode: focusNode,
      style: ElevatedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: background.withValues(alpha: 0.45),
        disabledForegroundColor: foreground.withValues(alpha: 0.8),
        elevation: 0,
        shadowColor: Colors.transparent,
        minimumSize: size,
        maximumSize: const Size(double.infinity, height),
        padding: padding,
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: shape,
        textStyle: textStyle,
      ),
      child: _content(foreground),
    );
  }

  Widget _content(Color color) {
    if (loading) {
      return SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: color),
      );
    }
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    if (icon == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Flexible(child: text),
      ],
    );
  }
}

/// The action row at the bottom of a popup: buttons side by side with the
/// same gap, centered unless [alignment] says otherwise.
class AppDialogActions extends StatelessWidget {
  const AppDialogActions({
    super.key,
    required this.children,
    this.alignment = MainAxisAlignment.center,
  });

  final List<Widget> children;
  final MainAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.max,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: AppDialogButton.gap),
          children[i],
        ],
      ],
    );
  }
}
