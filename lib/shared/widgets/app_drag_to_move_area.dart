import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import '../../core/window_manager/windows_manage_helper.dart';

/// Drag anywhere in [child] to move the frameless window.
///
/// Buttons inside still get their taps, and text fields keep their own drag
/// (text selection), because the deeper gesture wins.
class AppDragToMoveArea extends StatelessWidget {
  final Widget child;

  /// Double-click maximizes or restores. Turn it off when [child] holds
  /// buttons: a double-click detector delays every single click inside.
  final bool maximizeOnDoubleTap;

  const AppDragToMoveArea({
    super.key,
    required this.child,
    this.maximizeOnDoubleTap = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (_) => windowManager.startDragging(),
      onDoubleTap: maximizeOnDoubleTap
          ? WindowsManageHelper.toggleFullScreen
          : null,
      child: child,
    );
  }
}
