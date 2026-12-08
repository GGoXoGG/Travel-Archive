import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/design/app_motion.dart';

ScrollPhysics appAdaptiveScrollPhysics(
  BuildContext context, {
  ScrollPhysics? parent,
}) {
  final platform = Theme.of(context).platform;
  return switch (platform) {
    TargetPlatform.iOS ||
    TargetPlatform.macOS => BouncingScrollPhysics(parent: parent),
    _ => ClampingScrollPhysics(parent: parent),
  };
}

class MotionDurations {
  static const tap = AppMotion.instant;
  static const card = AppMotion.standard;
  static const section = AppMotion.standard;
  static const skeletonSwap = AppMotion.standard;
  static const progress = AppMotion.progress;
  static const progressSync = AppMotion.progressSync;
  static const page = AppMotion.emphasized;
  static const nav = AppMotion.emphasized;

  const MotionDurations._();
}

class MotionCurves {
  static const entrance = AppMotion.revealCurve;
  static const tap = AppMotion.pressCurve;
  static const progress = AppMotion.progressCurve;

  const MotionCurves._();
}

/// A route-local budget for structural entrance motion. Descendants may mount
/// at different times as data arrives, but only the first meaningful groups
/// receive motion. The rest render immediately and remain readable.
class MotionEntranceScope extends StatefulWidget {
  final Widget child;
  final int maximumAnimatedGroups;

  const MotionEntranceScope({
    super.key,
    required this.child,
    this.maximumAnimatedGroups = AppMotion.maxStaggeredItems,
  });

  static bool claim(BuildContext context, Object token) =>
      context
          .dependOnInheritedWidgetOfExactType<_MotionEntranceBudgetProvider>()
          ?.budget
          .claim(token) ??
      true;

  @override
  State<MotionEntranceScope> createState() => _MotionEntranceScopeState();
}

class _MotionEntranceScopeState extends State<MotionEntranceScope> {
  late _MotionEntranceBudget _budget;

  @override
  void initState() {
    super.initState();
    _budget = _MotionEntranceBudget(widget.maximumAnimatedGroups);
  }

  @override
  void didUpdateWidget(covariant MotionEntranceScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.maximumAnimatedGroups != widget.maximumAnimatedGroups) {
      _budget = _MotionEntranceBudget(widget.maximumAnimatedGroups);
    }
  }

  @override
  Widget build(BuildContext context) =>
      _MotionEntranceBudgetProvider(budget: _budget, child: widget.child);
}

class _MotionEntranceBudget {
  _MotionEntranceBudget(this.maximumAnimatedGroups);

  final int maximumAnimatedGroups;
  final Set<Object> _claims = <Object>{};

  bool claim(Object token) {
    if (_claims.contains(token)) return true;
    if (_claims.length >= maximumAnimatedGroups) return false;
    _claims.add(token);
    return true;
  }
}

class _MotionEntranceBudgetProvider extends InheritedWidget {
  const _MotionEntranceBudgetProvider({
    required this.budget,
    required super.child,
  });

  final _MotionEntranceBudget budget;

  @override
  bool updateShouldNotify(_MotionEntranceBudgetProvider oldWidget) =>
      budget != oldWidget.budget;
}

class PressableScale extends StatefulWidget {
  final Widget? child;
  final Widget Function(BuildContext context, bool pressed)? builder;
  final bool enabled;
  final double pressedScale;
  final double pressedOpacity;
  final Duration duration;
  final Curve curve;

  const PressableScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.985,
    this.pressedOpacity = 1,
    this.duration = MotionDurations.tap,
    this.curve = MotionCurves.tap,
  }) : builder = null;

  const PressableScale.builder({
    super.key,
    required this.builder,
    this.enabled = true,
    this.pressedScale = 0.985,
    this.pressedOpacity = 1,
    this.duration = MotionDurations.tap,
    this.curve = MotionCurves.tap,
  }) : child = null;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.builder?.call(context, _pressed) ?? widget.child!;
    final reduceMotion = AppMotion.reduceMotionOf(context);
    final duration = AppMotion.durationOf(
      context,
      widget.duration,
      reducedDuration: AppMotion.schemeOf(
        context,
      ).resolve(kind: AppMotionKind.effects).duration,
    );

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedOpacity(
        opacity: widget.enabled && _pressed ? widget.pressedOpacity : 1,
        duration: duration,
        curve: widget.curve,
        child: AnimatedScale(
          scale: widget.enabled && _pressed && !reduceMotion
              ? widget.pressedScale
              : 1,
          duration: duration,
          curve: widget.curve,
          // Ink paints on the nearest Material. Keep that paint surface inside
          // the scale transform so text, border and background move together.
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

class AnimatedSectionReveal extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double beginOffsetY;
  final bool enabled;

  const AnimatedSectionReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = MotionDurations.section,
    this.beginOffsetY = 0.024,
    this.enabled = true,
  });

  @override
  State<AnimatedSectionReveal> createState() => _AnimatedSectionRevealState();
}

class StaggeredRevealItem extends StatelessWidget {
  final int index;
  final Widget child;
  final int maxAnimatedItems;
  final double beginOffsetY;
  final Duration duration;
  final bool enabled;

  const StaggeredRevealItem({
    super.key,
    required this.index,
    required this.child,
    this.maxAnimatedItems = AppMotion.maxStaggeredItems,
    this.beginOffsetY = 0.024,
    this.duration = MotionDurations.section,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveLimit = math.min(
      maxAnimatedItems,
      AppMotion.maxStaggeredItems,
    );
    if (!enabled || index >= effectiveLimit) return child;
    return AnimatedSectionReveal(
      delay: AppMotion.revealDelayForIndex(index),
      duration: duration,
      beginOffsetY: beginOffsetY,
      enabled: enabled,
      child: child,
    );
  }
}

class _AnimatedSectionRevealState extends State<AnimatedSectionReveal> {
  final Object _budgetToken = Object();
  Timer? _timer;
  bool _visible = false;
  bool _reduceMotion = false;
  bool _scheduled = false;
  bool _entranceAllowed = true;

  bool get _motionEnabled => widget.enabled && _entranceAllowed;

  @override
  void initState() {
    super.initState();
    _visible = !widget.enabled;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _entranceAllowed = MotionEntranceScope.claim(context, _budgetToken);
    final reduceMotion = AppMotion.reduceMotionOf(context);
    if (_scheduled && reduceMotion == _reduceMotion) return;
    _reduceMotion = reduceMotion;
    // Reduced motion is a no-animation contract, not a zero-duration reveal
    // scheduled for a later frame. Keeping the content visible immediately
    // prevents first-frame flashes and geometry shifts on route entry.
    if (_reduceMotion || !_motionEnabled) {
      _timer?.cancel();
      _scheduled = true;
      _visible = true;
      return;
    }
    if (_scheduled && _visible) {
      _timer?.cancel();
      return;
    }
    _scheduled = true;
    _scheduleReveal();
  }

  @override
  void didUpdateWidget(covariant AnimatedSectionReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.delay != widget.delay ||
        oldWidget.duration != widget.duration) {
      _scheduleReveal(restart: !_visible);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _scheduleReveal({bool restart = true}) {
    _timer?.cancel();
    if (!_motionEnabled) {
      _visible = true;
      return;
    }
    if (!restart && _visible) return;
    _visible = false;
    final requestedDelay = widget.delay > AppMotion.maxRevealDelay
        ? AppMotion.maxRevealDelay
        : widget.delay;
    final delay = _reduceMotion ? Duration.zero : requestedDelay;
    if (delay == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_visible) setState(() => _visible = true);
      });
      return;
    }
    _timer = Timer(delay, () {
      if (mounted) {
        setState(() => _visible = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.durationOf(context, widget.duration);
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: duration,
      curve: MotionCurves.entrance,
      child: AnimatedSlide(
        offset: Offset(0, _visible || _reduceMotion ? 0 : widget.beginOffsetY),
        duration: duration,
        curve: MotionCurves.entrance,
        child: widget.child,
      ),
    );
  }
}

class MotionFadeSwitcher extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final double beginOffsetX;
  final double beginOffsetY;
  final Curve switchInCurve;
  final Curve switchOutCurve;

  const MotionFadeSwitcher({
    super.key,
    required this.child,
    this.duration = MotionDurations.card,
    this.beginOffsetX = 0,
    this.beginOffsetY = 0,
    this.switchInCurve = MotionCurves.entrance,
    this.switchOutCurve = AppMotion.standardExitCurve,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotionOf(context);
    final effectiveDuration = reduceMotion
        ? AppMotion.schemeOf(
            context,
          ).resolve(kind: AppMotionKind.effects).duration
        : duration;
    return AnimatedSwitcher(
      duration: effectiveDuration,
      switchInCurve: switchInCurve,
      switchOutCurve: switchOutCurve,
      layoutBuilder: (currentChild, previousChildren) {
        return ClipRect(
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              for (final previous in previousChildren)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ExcludeSemantics(child: previous),
                  ),
                ),
              ?currentChild,
            ],
          ),
        );
      },
      transitionBuilder: (child, animation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: switchInCurve,
          reverseCurve: switchOutCurve,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: reduceMotion
                  ? Offset.zero
                  : Offset(beginOffsetX, beginOffsetY),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class MotionDirectionalSwitcher extends StatefulWidget {
  final Widget child;
  final bool forward;
  final Duration duration;
  final double travel;

  const MotionDirectionalSwitcher({
    super.key,
    required this.child,
    required this.forward,
    this.duration = AppMotion.emphasized,
    this.travel = 0.045,
  });

  @override
  State<MotionDirectionalSwitcher> createState() =>
      _MotionDirectionalSwitcherState();
}

class _MotionDirectionalSwitcherState extends State<MotionDirectionalSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Widget _currentChild;
  Widget? _previousChild;
  bool _forward = true;

  @override
  void initState() {
    super.initState();
    _currentChild = widget.child;
    _forward = widget.forward;
    _controller = AnimationController(vsync: this, value: 1)
      ..addStatusListener(_handleAnimationStatus);
  }

  @override
  void didUpdateWidget(covariant MotionDirectionalSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (Widget.canUpdate(oldWidget.child, widget.child) &&
        oldWidget.child.key == widget.child.key) {
      _currentChild = widget.child;
      return;
    }
    _previousChild = _currentChild;
    _currentChild = widget.child;
    _forward = widget.forward;
    if (AppMotion.reduceMotionOf(context)) {
      _previousChild = null;
      _controller.value = 1;
      return;
    }
    _controller
      ..duration = widget.duration
      ..forward(from: 0);
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _previousChild == null) return;
    setState(() => _previousChild = null);
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_handleAnimationStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotionOf(context);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.sharedAxisForwardCurve,
      reverseCurve: AppMotion.sharedAxisReverseCurve,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) {
        final progress = curved.value;
        final previous = _previousChild;
        final direction = _forward ? 1.0 : -1.0;
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            if (previous != null)
              Opacity(
                // Keep the outgoing child's geometry during the hand-off so
                // differently sized steps do not make the page jump. It must
                // not remain visible, though: fading two bordered surfaces on
                // top of each other creates ghost text and double outlines.
                opacity: 0,
                child: IgnorePointer(child: ExcludeSemantics(child: previous)),
              ),
            FractionalTranslation(
              translation: reduceMotion
                  ? Offset.zero
                  : Offset(direction * widget.travel * (1 - progress), 0),
              child: _currentChild,
            ),
          ],
        );
      },
    );
  }
}

class AnimatedCountText extends StatefulWidget {
  final double value;
  final TextStyle? style;
  final int fractionDigits;
  final String prefix;
  final String suffix;
  final bool enabled;
  final Duration delay;
  final Duration duration;
  final Curve curve;

  const AnimatedCountText({
    super.key,
    required this.value,
    this.style,
    this.fractionDigits = 0,
    this.prefix = '',
    this.suffix = '',
    this.enabled = true,
    this.delay = Duration.zero,
    this.duration = MotionDurations.progress,
    this.curve = MotionCurves.progress,
  });

  @override
  State<AnimatedCountText> createState() => _AnimatedCountTextState();
}

class _AnimatedCountTextState extends State<AnimatedCountText> {
  Timer? _timer;
  bool _ready = false;
  double _animationStart = 0;
  double _displayedValue = 0;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant AnimatedCountText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value ||
        oldWidget.delay != widget.delay ||
        oldWidget.enabled != widget.enabled) {
      // Preserve the currently rendered value, including when a new update
      // interrupts an in-flight count. Restarting from zero breaks continuity
      // and makes small live updates look much larger than they are.
      _animationStart = _displayedValue;
      _schedule();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    if (!widget.enabled) {
      _ready = true;
      return;
    }
    if (widget.delay == Duration.zero) {
      _ready = true;
      return;
    }
    _ready = false;
    _timer = Timer(widget.delay, () {
      if (mounted) {
        setState(() => _ready = true);
      }
    });
  }

  String _format(double value) {
    return widget.fractionDigits == 0
        ? value.round().toString()
        : value.toStringAsFixed(widget.fractionDigits);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || AppMotion.reduceMotionOf(context)) {
      _displayedValue = widget.value;
      return Text(
        '${widget.prefix}${_format(widget.value)}${widget.suffix}',
        style: widget.style,
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: _animationStart,
        end: _ready ? widget.value : _animationStart,
      ),
      duration: widget.duration,
      curve: widget.curve,
      builder: (context, animatedValue, _) {
        _displayedValue = animatedValue;
        return Text(
          '${widget.prefix}${_format(animatedValue)}${widget.suffix}',
          style: widget.style,
        );
      },
    );
  }
}

class DirectionalChevronIcon extends StatelessWidget {
  final Color? color;
  final double? size;
  final bool rounded;

  const DirectionalChevronIcon({
    super.key,
    this.color,
    this.size,
    this.rounded = false,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final icon = rounded
        ? (isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded)
        : (isRtl ? Icons.chevron_left : Icons.chevron_right);

    return Icon(icon, color: color, size: size);
  }
}

class DirectionalForwardIcon extends StatelessWidget {
  final Color? color;
  final double? size;
  final bool ios;

  const DirectionalForwardIcon({
    super.key,
    this.color,
    this.size,
    this.ios = false,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final icon = ios
        ? (isRtl
              ? Icons.arrow_back_ios_new_rounded
              : Icons.arrow_forward_ios_rounded)
        : (isRtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded);

    return Icon(icon, color: color, size: size);
  }
}
