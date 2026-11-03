import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_commands.dart';
import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_shortcuts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<OnlineIdCommand> commands;
  late FocusNode pageNode;
  late FocusNode dialogNode;

  Future<void> pumpPage(WidgetTester tester) async {
    addTearDown(pageNode.dispose);
    addTearDown(dialogNode.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            Focus(focusNode: dialogNode, child: const SizedBox()),
            OnlineIdShortcuts(
              onCommand: (_, command) {
                commands.add(command);
                dialogNode.requestFocus();
              },
              child: Focus(focusNode: pageNode, child: const SizedBox()),
            ),
          ],
        ),
      ),
    );
    pageNode.requestFocus();
    await tester.pump();
  }

  Future<void> closeDialog(WidgetTester tester) async {
    pageNode.requestFocus();
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(key);
    await tester.pump();
    await tester.sendKeyUpEvent(key);
    await tester.pump();
  }

  setUp(() {
    commands = [];
    pageNode = FocusNode();
    dialogNode = FocusNode();
  });

  testWidgets('Ctrl+P resets the password when P is released', (tester) async {
    await pumpPage(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyP);
    expect(commands, isEmpty);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(commands, [OnlineIdCommand.resetPassword]);
  });

  testWidgets('Ctrl+P+I resets the PIN only', (tester) async {
    await pumpPage(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyI);
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyI);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(commands, [OnlineIdCommand.resetPin]);
  });

  testWidgets('Ctrl+I alone does nothing', (tester) async {
    await pumpPage(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tap(tester, LogicalKeyboardKey.keyI);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(commands, isEmpty);
  });

  testWidgets('Ctrl+I does nothing after a Ctrl+P+I dialog was closed', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyI);
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyI);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await closeDialog(tester);
    commands.clear();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tap(tester, LogicalKeyboardKey.keyI);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(commands, isEmpty);
  });

  testWidgets('P alone does nothing after a Ctrl+P+I dialog was closed', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyI);
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyI);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await closeDialog(tester);
    commands.clear();

    await tap(tester, LogicalKeyboardKey.keyP);

    expect(commands, isEmpty);
  });
}
