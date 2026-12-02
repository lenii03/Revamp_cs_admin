import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

/// Rounds, borders and makes the frameless window resizable from its edges.
///
/// When the window is maximized or full screen it fills the screen, so the
/// corners become square and the border and resize edges are removed.
class AppWindowResizeFrame extends StatefulWidget {
  const AppWindowResizeFrame({
    super.key,
    required this.child,
    this.showWindowFrame = true,
    this.resizable = true,
  });

  final Widget child;
  final bool showWindowFrame;

  /// Whether the edges resize the window. The app-wide frame turns this off
  /// so the fixed-size login and splash cannot be resized; the main layout
  /// adds its own resizable frame.
  final bool resizable;

  /// The corner radius pages should use for their own clipping: [radius]
  /// normally, and 0 while the window fills the screen.
  static double cornerRadiusOf(BuildContext context, double radius) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_WindowFillsScreenScope>();
    return (scope?.fillsScreen ?? false) ? 0 : radius;
  }

  @override
  State<AppWindowResizeFrame> createState() => _AppWindowResizeFrameState();
}

class _AppWindowResizeFrameState extends State<AppWindowResizeFrame>
    with WindowListener {
  static const double _resizeArea = 6;
  static const double _cornerRadius = 10;

  bool _isMaximized = false;
  bool _isFullScreen = false;

  bool get _fillsScreen => _isMaximized || _isFullScreen;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _syncWindowState();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<void> _syncWindowState() async {
    final isMaximized = await windowManager.isMaximized();
    final isFullScreen = await windowManager.isFullScreen();
    if (!mounted) return;
    setState(() {
      _isMaximized = isMaximized;
      _isFullScreen = isFullScreen;
    });
  }

  @override
  void onWindowMaximize() => setState(() => _isMaximized = true);

  @override
  void onWindowUnmaximize() => setState(() => _isMaximized = false);

  @override
  void onWindowEnterFullScreen() => setState(() => _isFullScreen = true);

  @override
  void onWindowLeaveFullScreen() => setState(() => _isFullScreen = false);

  // Login and main windows are resized after a restore; resync in case a
  // maximize event was missed during the switch.
  @override
  void onWindowResized() => _syncWindowState();

  @override
  Widget build(BuildContext context) {
    final fillsScreen = _fillsScreen;
    final borderColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF233246)
        : const Color(0xFFD5DEE9);
    final borderRadius = BorderRadius.circular(fillsScreen ? 0 : _cornerRadius);
    // Keep the same widget tree in both states so toggling maximize does not
    // rebuild the page and lose its state (typed text, selections).
    final content = _WindowFillsScreenScope(
      fillsScreen: fillsScreen,
      child: ClipRRect(
        borderRadius: borderRadius,
        clipBehavior: fillsScreen ? Clip.none : Clip.antiAlias,
        child: widget.child,
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        content,
        if (!fillsScreen && widget.showWindowFrame)
          _buildBorder(borderRadius, borderColor),
        if (!fillsScreen && widget.resizable) ..._buildResizeAreas(),
      ],
    );
  }

  Widget _buildBorder(BorderRadius borderRadius, Color borderColor) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(color: borderColor),
        ),
      ),
    );
  }

  List<Widget> _buildResizeAreas() {
    return [
      _ResizeArea(
        alignment: Alignment.topCenter,
        cursor: SystemMouseCursors.resizeUpDown,
        edge: ResizeEdge.top,
        width: double.infinity,
        height: _resizeArea,
      ),
      _ResizeArea(
        alignment: Alignment.bottomCenter,
        cursor: SystemMouseCursors.resizeUpDown,
        edge: ResizeEdge.bottom,
        width: double.infinity,
        height: _resizeArea,
      ),
      _ResizeArea(
        alignment: Alignment.centerLeft,
        cursor: SystemMouseCursors.resizeLeftRight,
        edge: ResizeEdge.left,
        width: _resizeArea,
        height: double.infinity,
      ),
      _ResizeArea(
        alignment: Alignment.centerRight,
        cursor: SystemMouseCursors.resizeLeftRight,
        edge: ResizeEdge.right,
        width: _resizeArea,
        height: double.infinity,
      ),
      _ResizeArea(
        alignment: Alignment.topLeft,
        cursor: SystemMouseCursors.resizeUpLeftDownRight,
        edge: ResizeEdge.topLeft,
        width: _resizeArea * 2,
        height: _resizeArea * 2,
      ),
      _ResizeArea(
        alignment: Alignment.topRight,
        cursor: SystemMouseCursors.resizeUpRightDownLeft,
        edge: ResizeEdge.topRight,
        width: _resizeArea * 2,
        height: _resizeArea * 2,
      ),
      _ResizeArea(
        alignment: Alignment.bottomLeft,
        cursor: SystemMouseCursors.resizeUpRightDownLeft,
        edge: ResizeEdge.bottomLeft,
        width: _resizeArea * 2,
        height: _resizeArea * 2,
      ),
      _ResizeArea(
        alignment: Alignment.bottomRight,
        cursor: SystemMouseCursors.resizeUpLeftDownRight,
        edge: ResizeEdge.bottomRight,
        width: _resizeArea * 2,
        height: _resizeArea * 2,
      ),
    ];
  }
}

class _WindowFillsScreenScope extends InheritedWidget {
  const _WindowFillsScreenScope({
    required this.fillsScreen,
    required super.child,
  });

  final bool fillsScreen;

  @override
  bool updateShouldNotify(_WindowFillsScreenScope oldWidget) =>
      fillsScreen != oldWidget.fillsScreen;
}

class _ResizeArea extends StatelessWidget {
  const _ResizeArea({
    required this.alignment,
    required this.cursor,
    required this.edge,
    required this.width,
    required this.height,
  });

  final Alignment alignment;
  final MouseCursor cursor;
  final ResizeEdge edge;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: MouseRegion(
        cursor: cursor,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanStart: (_) => windowManager.startResizing(edge),
          child: SizedBox(width: width, height: height),
        ),
      ),
    );
  }
}
