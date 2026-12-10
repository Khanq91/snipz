import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/social_sign_in_buttons/social_sign_in_buttons.dart';
import 'package:snipz/registry.dart';

Widget _host(Widget child, {bool reduced = false, bool dark = false}) =>
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(child: SizedBox(width: 320, height: 460, child: child)),
      ),
    );

Finder _provider(String name) => find.text('Continue with $name');

void main() {
  testWidgets('Gallery folds by index, expands the account, and resets focus', (
    tester,
  ) async {
    final demo = componentRegistry['social_sign_in_buttons']!;
    await tester.pumpWidget(_host(Builder(builder: demo.builder)));
    final kakaoY = tester.getTopLeft(_provider('Kakao')).dy;
    final googleY = tester.getTopLeft(_provider('Google')).dy;
    final appleY = tester.getTopLeft(_provider('Apple')).dy;

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text('Opening Google…'), findsOneWidget);
    expect(_provider('Apple').hitTestable(), findsNothing);
    expect(find.text('Continue with email').hitTestable(), findsNothing);

    await tester.pump(const Duration(milliseconds: 25));
    final earlyAppleY = tester.getTopLeft(_provider('Apple')).dy;
    final earlyGoogleY = tester.getTopLeft(_provider('Google')).dy;
    expect(earlyGoogleY, lessThan(googleY));
    // The row's y movement is from Kakao folding. Its own slot stays full
    // until its 80 ms delay elapses.
    expect(appleY - earlyAppleY, closeTo(googleY - earlyGoogleY, .01));
    final appleOpacity = find.ancestor(
      of: _provider('Apple'),
      matching: find.byType(Opacity),
    );
    expect(tester.widget<Opacity>(appleOpacity.first).opacity, 1);
    await tester.pump(const Duration(milliseconds: 75));
    expect(tester.widget<Opacity>(appleOpacity.first).opacity, lessThan(1));
    await tester.pump(const Duration(milliseconds: 1399));
    expect(find.text('Opening Google…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(find.text('Google account connected'), findsOneWidget);
    expect(find.text('Continue as Seoyeon Kim'), findsOneWidget);
    expect(find.text('seoyeon@example.com'), findsOneWidget);

    await tester.pumpAndSettle();
    final button = find
        .ancestor(
          of: find.text('Continue as Seoyeon Kim'),
          matching: find.byType(GestureDetector),
        )
        .first;
    expect(tester.getSize(button).height, 72);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(tester.widget<Opacity>(appleOpacity.first).opacity, greaterThan(0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_provider('Kakao')).dy, kakaoY);
    expect(tester.getTopLeft(_provider('Apple')).dy, appleY);
    final firstProvider = find
        .ancestor(
          of: _provider('Kakao'),
          matching: find.byType(FocusableActionDetector),
        )
        .first;
    expect(
      tester.widget<FocusableActionDetector>(firstProvider).focusNode!.hasFocus,
      isTrue,
    );
    await tester.tap(find.text('Continue with email'));
    await tester.pump();
    expect(find.text('Taking you to the email screen'), findsOneWidget);
  });

  testWidgets('dark Gallery skips visual motion and waits 300 ms', (
    tester,
  ) async {
    final demo = componentRegistry['social_sign_in_buttons']!;
    await tester.pumpWidget(
      _host(Builder(builder: demo.builder), dark: true, reduced: true),
    );
    await tester.tap(_provider('Apple'));
    await tester.pump();
    expect(_provider('Google').hitTestable(), findsNothing);
    expect(find.text('Opening Apple…'), findsOneWidget);
    final settledAppleY = tester.getTopLeft(_provider('Apple')).dy;
    await tester.pump(const Duration(milliseconds: 299));
    expect(tester.getTopLeft(_provider('Apple')).dy, settledAppleY);
    expect(find.text('Continue as Seoyeon Kim'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(find.text('s.kim@example.com'), findsOneWidget);
    expect(find.text('Use another method').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Use another method'));
    await tester.pumpAndSettle();
    expect(_provider('Google').hitTestable(), findsOneWidget);
    expect(find.text('Last used'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a pending provider blocks reentry and failure restores choices',
    (tester) async {
      final result = Completer<SocialSignInAccount?>();
      var requests = 0;
      await tester.pumpWidget(
        _host(
          SocialSignInButtons(
            onConnect: (provider) {
              expect(provider, SocialSignInProvider.kakao);
              requests++;
              return result.future;
            },
            onEmail: () {},
            animate: false,
          ),
        ),
      );
      await tester.tap(_provider('Kakao'));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.tap(_provider('Kakao'));
      expect(requests, 1);
      expect(find.text('Opening Kakao…'), findsOneWidget);
      result.completeError(StateError('Account service rejected the request'));
      await tester.pumpAndSettle();
      expect(find.text('Could not connect to Kakao'), findsOneWidget);
      expect(_provider('Google').hitTestable(), findsOneWidget);
      expect(find.text('Continue with email').hitTestable(), findsOneWidget);
    },
  );
}
