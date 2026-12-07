import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '_dock_motion.dart';

/// Slides the mini player between tracks and drives its surrounding dock.
class MuziczDockTrackSwipe extends StatefulWidget {
  const MuziczDockTrackSwipe({
    super.key,
    required this.child,
    required this.onNext,
    required this.onPrevious,
    this.onError,
  });

  final Widget child;
  final FutureOr<void> Function() onNext;
  final FutureOr<void> Function() onPrevious;
  final void Function(Object, StackTrace)? onError;

  @override
  State<MuziczDockTrackSwipe> createState() => _MuziczDockTrackSwipeState();
}

class _MuziczDockTrackSwipeState extends State<MuziczDockTrackSwipe>
    with SingleTickerProviderStateMixin {
  late final _offset = AnimationController.unbounded(vsync: this)
    ..addListener(_notifyDock);
  double _width = 1;
  bool _busy = false;
  bool _returning = false;
  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  void _notifyDock() {
    if (mounted && !_returning) {
      DockSwipeNotification(_offset.value / _width).dispatch(context);
    }
  }

  Future<void> _returnHome() async {
    _returning = true;
    const DockSwipeNotification(0, release: true).dispatch(context);
    try {
      await _offset
          .animateTo(
            0,
            duration: _reduced
                ? Duration.zero
                : const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          )
          .orCancel;
    } on TickerCanceled {
      // The next drag or disposal owns the offset now.
    }
  }

  Future<void> _finish(double velocity) async {
    if (_busy) return;
    final fast = velocity.abs() > 450;
    if (!fast && _offset.value.abs() <= _width * .22) {
      await _returnHome();
      return;
    }
    _busy = true;
    final direction = fast ? velocity.sign : _offset.value.sign;
    try {
      await _offset
          .animateTo(
            direction * _width,
            duration: _reduced
                ? Duration.zero
                : const Duration(milliseconds: 130),
            curve: Curves.easeOutCubic,
          )
          .orCancel;
      if (!mounted) return;
      await (direction < 0 ? widget.onNext() : widget.onPrevious());
      if (!mounted) return;
      unawaited(HapticFeedback.selectionClick());
      _offset.value = -direction * _width * .65;
      await _returnHome();
    } on TickerCanceled {
      // The player left the dock during the swipe.
    } catch (error, stackTrace) {
      if (mounted) {
        final handler = widget.onError;
        if (handler != null) {
          handler(error, stackTrace);
        } else {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stackTrace,
              library: 'Muzicz Bottom Dock',
            ),
          );
        }
      }
    } finally {
      _busy = false;
      if (mounted) {
        final needsRelease = !_returning;
        _returning = true;
        _offset.value = 0;
        if (needsRelease) {
          const DockSwipeNotification(0, release: true).dispatch(context);
        }
      }
    }
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) {
      _width = constraints.maxWidth.clamp(1.0, double.infinity);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) {
          if (!_busy) {
            _offset.stop();
            _returning = false;
          }
        },
        onHorizontalDragUpdate: (details) {
          if (!_busy) {
            _offset.value = (_offset.value + details.delta.dx).clamp(
              -_width,
              _width,
            );
          }
        },
        onHorizontalDragEnd: (details) => _finish(details.primaryVelocity ?? 0),
        onHorizontalDragCancel: () {
          if (!_busy) _returnHome();
        },
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _offset,
            child: widget.child,
            builder: (_, child) => Transform.translate(
              offset: Offset(_reduced ? 0 : _offset.value, 0),
              child: Opacity(
                opacity: _reduced
                    ? 1
                    : (1 - _offset.value.abs() / _width).clamp(0.0, 1.0),
                child: child,
              ),
            ),
          ),
        ),
      );
    },
  );
}
