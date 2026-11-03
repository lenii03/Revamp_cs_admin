import 'package:el_csadmin/features/online/online_id/presentation/widgets/reset_online_id_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int submits;

  Future<void> open(WidgetTester tester) async {
    submits = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => ResetOnlineIdDialog(
                  isPassword: true,
                  loginId: 'U1',
                  onSubmit: () => submits++,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder secondStep() => find.text('Are you sure you want to reset Password?');

  testWidgets('Enter goes through both steps and submits once', (tester) async {
    await open(tester);
    expect(find.text('Reset Password'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(secondStep(), findsOneWidget);
    expect(submits, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(submits, 1);
    expect(find.text('Reset Password'), findsNothing);
  });

  testWidgets('numpad Enter works too', (tester) async {
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    await tester.pumpAndSettle();
    expect(secondStep(), findsOneWidget);
  });

  testWidgets('holding Enter cannot pass the second step', (tester) async {
    await open(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(secondStep(), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(secondStep(), findsOneWidget);
    expect(submits, 0);
  });

  testWidgets('Esc on the second step cancels and keeps the dialog', (
    tester,
  ) async {
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(secondStep(), findsNothing);
    expect(find.text('Reset Password'), findsOneWidget);
    expect(submits, 0);
  });
}
