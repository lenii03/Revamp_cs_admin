import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'online_id_commands.dart';
class OnlineIdShortcuts extends StatefulWidget {
  const OnlineIdShortcuts({
    super.key,
    required this.child,
    this.onCommand = runOnlineIdCommand,
  });

  final Widget child;
  final void Function(BuildContext, OnlineIdCommand) onCommand;

  @override
  State<OnlineIdShortcuts> createState() => _OnlineIdShortcutsState();
}

class _OnlineIdShortcutsState extends State<OnlineIdShortcuts> {
  // Ctrl+P waits for P to be released so Ctrl+P+I can still reset the PIN.
  bool _ctrlPDown = false;

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyUpEvent) {
      if (key != LogicalKeyboardKey.keyP || !_ctrlPDown) {
        return KeyEventResult.ignored;
      }
      _run(OnlineIdCommand.resetPassword);
      return KeyEventResult.handled;
    }

    final keyboard = HardwareKeyboard.instance;
    if (!keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isShiftPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }

    final command = switch (key) {
      LogicalKeyboardKey.enter ||
      LogicalKeyboardKey.numpadEnter => OnlineIdCommand.create,
      LogicalKeyboardKey.keyE => OnlineIdCommand.edit,
      LogicalKeyboardKey.delete => OnlineIdCommand.delete,
      LogicalKeyboardKey.keyS => OnlineIdCommand.updateStatus,
      LogicalKeyboardKey.keyI when _ctrlPDown => OnlineIdCommand.resetPin,
      _ => null,
    };

    if (key == LogicalKeyboardKey.keyP) {
      if (event is KeyDownEvent) _ctrlPDown = true;
      return KeyEventResult.handled;
    }
    if (command == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent) _run(command);
    return KeyEventResult.handled;
  }

  // A command can open a dialog that takes focus, so P's release may never
  // reach this widget.
  void _run(OnlineIdCommand command) {
    _ctrlPDown = false;
    if (mounted) widget.onCommand(context, command);
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKeyEvent,
      child: widget.child,
    );
  }
}
