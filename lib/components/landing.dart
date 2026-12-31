import 'dart:async';

import 'package:flutter/material.dart';

/// Drops its child on the table when it's shown for the first time.
///
/// Tape and stickers inside it can use [Stuck] to come right after that.
class Landing extends StatefulWidget {
  final Duration delay;

  /// How much larger the child is at the start. Large things need less.
  final double lift;

  /// False when the child has been on the table before.
  final bool isNew;
  final Widget child;

  const Landing({
    super.key,
    this.delay = Duration.zero,
    this.lift = 0.45,
    this.isNew = true,
    required this.child,
  });

  @override
  State<Landing> createState() => _LandingState();
}

class _LandingState extends State<Landing> with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 600);

  late final _time = AnimationController(
    vsync: this,
    duration: _duration + widget.delay,
  );

  /// From 0 to 1 after the delay.
  late final Animation<double> _landing = CurvedAnimation(
    parent: _time,
    curve: Interval(
      widget.delay.inMilliseconds / _time.duration!.inMilliseconds,
      1,
    ),
  );

  /// Falls faster and faster, and is pressed down a little at the end.
  late final Animation<double> _height = _landing.drive(
    TweenSequence([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: -0.08,
        ).chain(CurveTween(curve: Curves.easeInQuad)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: -0.08,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 20,
      ),
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 40),
    ]),
  );

  late final Animation<double> _opacity = _landing.drive(
    CurveTween(curve: const Interval(0, 0.25)),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_time.isAnimating || _time.isCompleted) return;
    if (!widget.isNew || MediaQuery.disableAnimationsOf(context)) {
      _time.value = 1;
    } else {
      _time.forward();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      // Screen readers don't have to wait.
      alwaysIncludeSemantics: true,
      child: AnimatedBuilder(
        animation: _height,
        builder:
            (context, child) => Transform.rotate(
              angle: _height.value * widget.lift * 0.3,
              child: Transform.scale(
                scale: 1 + _height.value * widget.lift,
                child: child,
              ),
            ),
        child: _LandingScope(
          landing: _landing,
          child: RepaintBoundary(child: widget.child),
        ),
      ),
    );
  }
}

class _LandingScope extends InheritedWidget {
  final Animation<double> landing;

  const _LandingScope({required this.landing, required super.child});

  @override
  bool updateShouldNotify(_LandingScope oldWidget) =>
      oldWidget.landing != landing;
}

/// Pops up when the [Landing] around it has landed. Without one, it's just
/// there.
class Stuck extends StatelessWidget {
  final Widget child;

  const Stuck({super.key, required this.child});

  static final _pop = CurveTween(
    curve: const Interval(0.5, 1, curve: Curves.easeOutBack),
  );

  @override
  Widget build(BuildContext context) {
    final landing =
        context.dependOnInheritedWidgetOfExactType<_LandingScope>()?.landing;
    return ScaleTransition(
      scale: landing?.drive(_pop) ?? kAlwaysCompleteAnimation,
      child: child,
    );
  }
}

/// Shows its child only when loading takes a while. The phone has most days
/// already, and then a loading screen would just flash.
class SlowLoading extends StatefulWidget {
  final Widget child;

  const SlowLoading({super.key, required this.child});

  @override
  State<SlowLoading> createState() => _SlowLoadingState();
}

class _SlowLoadingState extends State<SlowLoading> {
  bool _isSlow = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(milliseconds: 600),
      () => setState(() => _isSlow = true),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _isSlow ? widget.child : const SizedBox.shrink();
}

/// Lays a new page on the one before, like a sheet of paper.
class PaperPageTransition extends PageTransitionsBuilder {
  const PaperPageTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final position = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return SlideTransition(
      position: position.drive(
        Tween(begin: const Offset(0, 1.1), end: Offset.zero),
      ),
      child: RotationTransition(
        // In turns, so about 6 degrees.
        turns: position.drive(Tween(begin: 0.017, end: 0)),
        child: child,
      ),
    );
  }
}
