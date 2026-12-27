import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

/// Fades and slides its [child] into place the first time it appears.
///
/// [index] makes items in a list appear one after another (a "stagger"):
/// item 0 starts at once, item 1 a moment later, and so on. Only the first
/// few items wait, so long lists never feel slow.
///
/// It uses one AnimationController (no timers), and it shows the child
/// immediately when the phone's "Remove animations" setting is on.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;

  /// Where the child starts, in pixels, before sliding to its place.
  final Offset offset;
  final Duration duration;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = const Offset(0, 24),
    this.duration = AppMotion.slow,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  static const int _maxStaggered = 6;

  late final Duration _delay =
      AppMotion.stagger * widget.index.clamp(0, _maxStaggered);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _delay + widget.duration,
  );

  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    // The first part of the timeline is the waiting time (the delay).
    curve: Interval(
      _delay.inMicroseconds / (_delay + widget.duration).inMicroseconds,
      1,
      curve: AppMotion.standard,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) {
        final t = _progress.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: widget.offset * (1 - t),
            child: child,
          ),
        );
      },
    );
  }
}

/// Shrinks its [child] slightly while a finger is pressing it, then springs
/// back: the "pressed" feeling of premium apps.
///
/// It only listens to the touch, so taps still go to the buttons and cards
/// inside. If the finger starts scrolling, the card returns to normal size.
class PressableScale extends StatefulWidget {
  final Widget child;
  final double pressedScale;

  const PressableScale({
    super.key,
    required this.child,
    this.pressedScale = 0.97,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;
  Offset? _downPosition;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) {
        _downPosition = event.position;
        _setPressed(true);
      },
      onPointerMove: (event) {
        // Moving more than a few pixels means a scroll, not a tap.
        final start = _downPosition;
        if (start != null && (event.position - start).distance > 8) {
          _setPressed(false);
        }
      },
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: _pressed ? AppMotion.fast : AppMotion.medium,
        curve: _pressed ? Curves.easeOut : AppMotion.pop,
        child: widget.child,
      ),
    );
  }
}

/// Smoothly cross-fades between a loading spinner, an error message and the
/// real content, instead of switching instantly.
class SmoothSwitcher extends StatelessWidget {
  final Widget child;

  const SmoothSwitcher({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.medium,
      switchInCurve: AppMotion.standard,
      switchOutCurve: Curves.easeIn,
      // Keep the new child at the top while sizes differ.
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, if (current != null) current],
      ),
      child: child,
    );
  }
}
