import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';
import 'stacking_toasts.dart';

const _saved = StackingToast(
  kind: StackingToastKind.success,
  title: 'Changes saved',
  detail: 'Spring campaign landing · just now',
);
const _allSaved = StackingToast(
  kind: StackingToastKind.success,
  title: 'All saved',
  detail: 'All 3 files uploaded',
);
const _comment = StackingToast(
  kind: StackingToastKind.information,
  title: 'Doyun Han left a comment',
  detail: '“Love this transition!”',
  actionLabel: 'View',
);
const _pending = StackingToast(
  kind: StackingToastKind.pending,
  title: 'Saving…',
  detail: '3 files · 12.4 MB',
);

final stackingToastsDemo = ComponentDemo(
  id: 'stacking_toasts',
  builder: (context) => const _Preview(),
  thumbnailBuilder: (context) => const _Preview(interactive: false),
  variants: [
    DemoVariant(
      id: 'stacked',
      label: 'Stacked',
      builder: (context) => const _Preview(),
      frozenBuilder: (context) => const _Preview(interactive: false),
    ),
    DemoVariant(
      id: 'expanded',
      label: 'Expanded',
      builder: (context) =>
          const _Preview(key: ValueKey('expanded'), expanded: true),
      frozenBuilder: (context) =>
          const _Preview(interactive: false, expanded: true),
    ),
  ],
);

class _Preview extends StatefulWidget {
  const _Preview({super.key, this.interactive = true, this.expanded = false});
  final bool interactive, expanded;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  final _stack = GlobalKey<StackingToastsState>();
  void _save() => _stack.currentState?.show(_pending, completion: _allSaved);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
    final surface = dark ? const Color(0xff13141c) : Colors.white;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 350,
            height: 390,
            child: IgnorePointer(
              ignoring: !widget.interactive,
              child: ExcludeFocus(
                excluding: !widget.interactive,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _button(
                            'Saved',
                            dark
                                ? const Color(0xff7ee8c0)
                                : const Color(0xff119c72),
                            ink,
                            surface,
                            () => _stack.currentState?.show(_saved),
                          ),
                          _button(
                            'Error',
                            dark
                                ? const Color(0xffff7d8c)
                                : const Color(0xffd93a55),
                            ink,
                            surface,
                            () => _stack.currentState?.show(
                              StackingToast(
                                kind: StackingToastKind.error,
                                title: 'Upload failed',
                                detail: 'Check your connection',
                                actionLabel: 'Retry',
                                onAction: _save,
                              ),
                            ),
                          ),
                          _button(
                            'New comment',
                            dark
                                ? const Color(0xffb7a4ff)
                                : const Color(0xff6a57f2),
                            ink,
                            surface,
                            () => _stack.currentState?.show(_comment),
                          ),
                          _button(
                            'Saving…',
                            dark
                                ? const Color(0xffffb26b)
                                : const Color(0xffd6731e),
                            ink,
                            surface,
                            _save,
                          ),
                        ],
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: StackingToasts(
                            key: _stack,
                            initialToasts: const [_saved, _comment],
                            animate: widget.interactive,
                            initiallyExpanded: widget.expanded,
                            frozenAt: widget.interactive ? null : 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button(
    String label,
    Color dot,
    Color ink,
    Color surface,
    VoidCallback tap,
  ) => TextButton(
    onPressed: tap,
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 38),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: surface,
      foregroundColor: ink,
      side: BorderSide(color: ink.withValues(alpha: .09)),
      shape: const StadiumBorder(),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
