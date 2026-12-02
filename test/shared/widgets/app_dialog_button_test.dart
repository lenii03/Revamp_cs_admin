import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/shared/widgets/app_dialog_button.dart';
import 'package:el_csadmin/shared/widgets/app_notice_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final theme in {'light': lightTheme(), 'dark': darkTheme()}.entries) {
    testWidgets('Log Out buttons have one size in the ${theme.key} theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme.value,
          home: const Scaffold(
            body: AppConfirmationDialog(
              title: 'Log Out',
              message: 'Are you sure you want to log out?',
              confirmLabel: 'Yes',
              cancelLabel: 'No',
              isDestructive: true,
              icon: Icons.logout_rounded,
            ),
          ),
        ),
      );

      final no = tester.getSize(find.widgetWithText(AppDialogButton, 'No'));
      final yes = tester.getSize(find.widgetWithText(AppDialogButton, 'Yes'));
      expect(no, const Size(AppDialogButton.minWidth, AppDialogButton.height));
      expect(yes, no);
      expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    });
  }

  testWidgets('loading shows a spinner and ignores taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AppDialogButton(
              label: 'Save',
              loading: true,
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Save'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(AppDialogButton));
    expect(taps, 0);
  });
}
