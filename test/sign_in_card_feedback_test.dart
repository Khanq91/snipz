import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/sign_in_card_feedback/sign_in_card_feedback.dart';
import 'package:snipz/registry.dart';

Widget _host(Widget child, {bool reduce = false}) => MaterialApp(
  theme: reduce ? ThemeData.dark() : ThemeData.light(),
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: Center(child: SizedBox(width: 300, height: 500, child: child)),
    ),
  ),
);

Future<void> _wait(WidgetTester tester, int ms) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump();
}

void main() {
  testWidgets(
    'wrong password is rejected after checking and selected for editing',
    (tester) async {
      String? received;
      await tester.pumpWidget(
        _host(
          SignInCardFeedback(
            initialEmail: 'learner@example.com',
            onSignIn: (email, password) async {
              received = password;
              expect(email, 'learner@example.com');
              return false;
            },
          ),
        ),
      );
      final password = find.byType(TextField).last;
      await tester.enterText(password, 'wrong');
      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(password).obscureText, false);
      await tester.tap(password);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _wait(tester, 1099);
      expect(received, 'wrong');
      expect(find.bySemanticsLabel('Checking'), findsOneWidget);
      expect(find.text('Wrong password · 2 tries left'), findsNothing);
      await tester.pump(const Duration(milliseconds: 2));
      await tester.pump();
      expect(find.text('Wrong password · 2 tries left'), findsOneWidget);
      expect(
        tester.widget<TextField>(password).controller!.selection,
        const TextSelection(baseOffset: 0, extentOffset: 5),
      );
      await tester.enterText(password, 'other');
      await tester.pump();
      expect(find.text('Wrong password · 2 tries left'), findsNothing);
    },
  );

  testWidgets(
    'dark Gallery succeeds, waits for the check and resets the password',
    (tester) async {
      final demo = componentRegistry['sign_in_card_feedback']!;
      await tester.pumpWidget(
        _host(Builder(builder: demo.builder), reduce: true),
      );
      final password = find.byType(TextField).last;
      await tester.enterText(password, 'lumen2026');
      await tester.tap(find.bySemanticsLabel('Sign in'));
      await _wait(tester, 1101);
      expect(find.bySemanticsLabel('Signed in'), findsOneWidget);
      expect(find.bySemanticsLabel('Use another account'), findsNothing);
      await _wait(tester, 651);
      expect(find.text('Welcome in, Seoyeon').hitTestable(), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Use another account'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(password).controller!.text, isEmpty);
      expect(tester.widget<TextField>(password).focusNode!.hasFocus, true);
    },
  );
}
