import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/shared/widgets/layout/logout_confirmation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<bool?> pressButton(WidgetTester tester, String label) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await confirmLogout(context),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to log out?'), findsOneWidget);

    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('Yes confirms the logout', (tester) async {
    expect(await pressButton(tester, 'Yes'), isTrue);
  });

  testWidgets('No cancels the logout', (tester) async {
    expect(await pressButton(tester, 'No'), isFalse);
  });

  Future<bool?> pressCloseButton(WidgetTester tester, String label) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await confirmCloseWindow(context),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(
      find.text('Are you sure you want to close this window?'),
      findsOneWidget,
    );

    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('Yes confirms closing the window', (tester) async {
    expect(await pressCloseButton(tester, 'Yes'), isTrue);
  });

  testWidgets('No keeps the window open', (tester) async {
    expect(await pressCloseButton(tester, 'No'), isFalse);
  });
}
