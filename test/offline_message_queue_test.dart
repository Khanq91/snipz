import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/offline_message_queue/offline_message_queue.dart';
import 'package:snipz/components/offline_message_queue/offline_message_queue_demo.dart';

const _initial = [
  OfflineQueueMessage('Check the draft', outgoing: true, queued: true),
];

Future<void> _advance(WidgetTester tester, int milliseconds) async {
  for (var left = milliseconds; left > 0; left -= 20) {
    await tester.pump(Duration(milliseconds: left < 20 ? left : 20));
  }
}

Widget _host(Widget child, {bool reduced = false, bool tickers = true}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(
          child: TickerMode(enabled: tickers, child: child),
        ),
      ),
    );

Future<void> _enter(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pump();
}

void main() {
  testWidgets('queues while reconnecting and flushes in order on schedule', (
    tester,
  ) async {
    final sent = <String>[];
    await tester.pumpWidget(
      _host(
        OfflineMessageQueue(
          title: 'Design team',
          initialMessages: _initial,
          onSend: sent.add,
          reconnectReply: 'Thanks, I will check',
        ),
      ),
    );
    await _advance(tester, 500);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text('Reconnecting…'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isTrue,
    );
    await _enter(tester, '  Check spacing  ');
    expect(find.text('Queued'), findsNWidgets(2));
    expect(sent, isEmpty);

    await _advance(tester, 1299);
    expect(find.text('Reconnecting…'), findsOneWidget);
    await _advance(tester, 1);
    expect(find.text('Sent 2 queued messages'), findsOneWidget);
    await _advance(tester, 299);
    expect(sent, isEmpty);
    await _advance(tester, 1);
    expect(sent, ['Check the draft']);
    expect(find.text('Queued'), findsOneWidget);
    await _advance(tester, 379);
    expect(sent, hasLength(1));
    await _advance(tester, 1);
    expect(sent, ['Check the draft', 'Check spacing']);
    expect(find.text('2:16 PM'), findsOneWidget);

    await _advance(tester, 1579);
    expect(find.bySemanticsLabel('Typing'), findsNothing);
    await _advance(tester, 1);
    expect(find.bySemanticsLabel('Typing'), findsOneWidget);
    await _advance(tester, 1299);
    expect(find.text('Thanks, I will check'), findsNothing);
    await _advance(tester, 1);
    expect(find.text('Thanks, I will check'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Follow-up');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(sent.last, 'Follow-up');
    expect(find.text('Sending'), findsOneWidget);
    await _advance(tester, 449);
    expect(find.text('Sending'), findsOneWidget);
    await _advance(tester, 1);
    expect(find.text('2:17 PM'), findsOneWidget);
  });

  testWidgets('interrupts a flush, then resumes pending rows after reconnect', (
    tester,
  ) async {
    final sent = <String>[];
    Widget conversation({required bool connected, bool tickers = true}) =>
        _host(
          OfflineMessageQueue(
            title: 'Design team',
            initialMessages: _initial,
            connected: connected,
            onSend: sent.add,
          ),
          tickers: tickers,
        );
    await tester.pumpWidget(conversation(connected: false));
    await _enter(tester, 'Second');
    await tester.pumpWidget(conversation(connected: true));
    await _advance(tester, 1400);
    await tester.pumpWidget(conversation(connected: true, tickers: false));
    await _advance(tester, 1500);
    expect(sent, isEmpty);
    await tester.pumpWidget(conversation(connected: true));
    await tester.pump();
    await _advance(tester, 200);
    expect(sent, ['Check the draft']);

    await _enter(tester, 'Already online');
    expect(find.text('Sending'), findsOneWidget);
    await tester.pumpWidget(conversation(connected: false));
    await _advance(tester, 450);
    expect(find.text('Sending'), findsNothing);
    expect(find.text('1 waiting · sends when online'), findsOneWidget);
    expect(sent, ['Check the draft', 'Already online']);

    await tester.pumpWidget(conversation(connected: true));
    await _advance(tester, 1600);
    expect(sent, ['Check the draft', 'Already online', 'Second']);
  });

  testWidgets(
    'reduces motion, preserves hidden queued messages and ignores IME composition',
    (tester) async {
      final sent = <String>[];
      final messages = List.generate(10, (index) => 'Message ${index + 1}');
      await tester.pumpWidget(
        _host(
          OfflineMessageQueue(
            title: 'Design team',
            initialMessages: [
              for (final message in messages)
                OfflineQueueMessage(message, outgoing: true, queued: true),
            ],
            reconnectReply: 'Done',
            onSend: sent.add,
          ),
          reduced: true,
        ),
      );
      expect(find.text('Message 1'), findsNothing);
      final field = find.byType(TextField);
      await tester.showKeyboard(field);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'Composing',
          selection: TextSelection.collapsed(offset: 9),
          composing: TextRange(start: 0, end: 9),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.text('10 waiting · sends when online'), findsOneWidget);
      await tester.enterText(field, '   ');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(find.text('10 waiting · sends when online'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Wi‑Fi connection'));
      await tester.pump();
      await _advance(tester, 299);
      expect(sent, isEmpty);
      await _advance(tester, 1);
      expect(sent, messages);
      expect(find.text('Sent 10 queued messages'), findsOneWidget);
      expect(find.text('Queued'), findsNothing);
      await _advance(tester, 599);
      expect(find.text('Done'), findsNothing);
      await _advance(tester, 1);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Back online'), findsNothing);
      await tester.enterText(field, 'x' * 62);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(sent.last, 'x' * 60);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Gallery samples render deterministically at narrow widths', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      for (final (time, label) in <(double, String)>[
        (.75, 'Reconnecting…'),
        (1.95, 'Back online'),
        (3.65, 'Typing'),
        (4.7, 'Sounds good, I’ll raise it and repost'),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Center(
              child: SizedBox(
                width: 280,
                height: 500,
                child: Builder(
                  builder: (context) =>
                      offlineMessageQueueDemo.scrubBuilder!(context, time),
                ),
              ),
            ),
          ),
        );
        expect(
          label == 'Typing' ? find.bySemanticsLabel(label) : find.text(label),
          findsOneWidget,
        );
        expect(find.byType(TextField), findsNothing);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        expect(tester.binding.hasScheduledFrame, isFalse);
        expect(tester.takeException(), isNull);
      }
    }
  });
}
