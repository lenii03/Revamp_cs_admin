import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_state.dart';
import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_action_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> show(WidgetTester tester, OnlineIdState state) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showOnlineIdActionResult(context, state),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a reset shows Success with the server message', (tester) async {
    await show(
      tester,
      const OnlineIdState(
        action: OnlineIdAction.resetPassword,
        actionStatus: OnlineIdActionStatus.success,
        actionTarget: 'U1',
        actionMessage: 'Password has been reset',
      ),
    );
    expect(find.text('Success'), findsOneWidget);
    expect(find.text('Password has been reset'), findsOneWidget);
  });

  testWidgets('a reset without a server message still says success', (
    tester,
  ) async {
    await show(
      tester,
      const OnlineIdState(
        action: OnlineIdAction.resetPin,
        actionStatus: OnlineIdActionStatus.success,
        actionTarget: 'U1',
      ),
    );
    expect(find.text('Reset PIN success'), findsOneWidget);
  });

  testWidgets('a failed reset shows Failed with the error', (tester) async {
    await show(
      tester,
      const OnlineIdState(
        action: OnlineIdAction.resetPin,
        actionStatus: OnlineIdActionStatus.failure,
        actionTarget: 'U1',
        actionMessage: 'denied',
      ),
    );
    expect(find.text('Failed'), findsOneWidget);
    expect(
      find.textContaining('Reset PIN with LoginId : U1 failed'),
      findsOneWidget,
    );
    expect(find.textContaining('denied'), findsOneWidget);
  });
}
