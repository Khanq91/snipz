import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'offline_message_queue.dart';

final offlineMessageQueueDemo = ComponentDemo(
  id: 'offline_message_queue',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(frozenAt: .8),
  scrubDuration: 4.8,
  scrubBuilder: (_, time) => _Preview(startConnecting: true, frozenAt: time),
  variants: [
    DemoVariant(
      id: 'offline',
      label: 'Offline',
      builder: (_) => const _Preview(key: ValueKey('offline')),
      frozenBuilder: (_) => const _Preview(frozenAt: .8),
    ),
    DemoVariant(
      id: 'reconnecting',
      label: 'Reconnecting',
      builder: (_) =>
          const _Preview(key: ValueKey('reconnecting'), startConnecting: true),
      frozenBuilder: (_) =>
          const _Preview(startConnecting: true, frozenAt: .75),
    ),
    DemoVariant(
      id: 'back-online',
      label: 'Back online',
      builder: (_) => const _Preview(startConnecting: true, frozenAt: 1.95),
      frozenBuilder: (_) =>
          const _Preview(startConnecting: true, frozenAt: 1.95),
    ),
    DemoVariant(
      id: 'typing',
      label: 'Typing',
      builder: (_) => const _Preview(startConnecting: true, frozenAt: 3.65),
      frozenBuilder: (_) =>
          const _Preview(startConnecting: true, frozenAt: 3.65),
    ),
    DemoVariant(
      id: 'online',
      label: 'Online',
      builder: (_) => const _Preview(startConnecting: true, frozenAt: 4.7),
      frozenBuilder: (_) =>
          const _Preview(startConnecting: true, frozenAt: 4.7),
    ),
  ],
);

class _Preview extends StatefulWidget {
  const _Preview({super.key, this.startConnecting = false, this.frozenAt});

  final bool startConnecting;
  final double? frozenAt;

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  late bool _connected = widget.startConnecting;

  @override
  void didUpdateWidget(_Preview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startConnecting != widget.startConnecting) {
      _connected = widget.startConnecting;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: OfflineMessageQueue(
              title: 'Design team',
              initialMessages: const [
                OfflineQueueMessage(
                  'Could you check the draft before the afternoon review?',
                ),
                OfflineQueueMessage('Sure, looking now', outgoing: true),
                OfflineQueueMessage(
                  'Maybe raise the color contrast a bit',
                  outgoing: true,
                  queued: true,
                ),
              ],
              connected: _connected,
              onConnectionChanged: (connected) =>
                  setState(() => _connected = connected),
              reconnectReply: 'Sounds good, I’ll raise it and repost',
              frozenAt: widget.frozenAt,
            ),
          ),
        ),
      ),
    );
  }
}
