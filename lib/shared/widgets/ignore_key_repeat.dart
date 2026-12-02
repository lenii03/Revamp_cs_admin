import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Stops a held key from repeating into the next focused control, so holding
/// Enter cannot run through several confirmation steps.
class IgnoreKeyRepeat extends StatelessWidget {
  const IgnoreKeyRepeat({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, event) => event is KeyRepeatEvent
          ? KeyEventResult.handled
          : KeyEventResult.ignored,
      child: child,
    );
  }
}
