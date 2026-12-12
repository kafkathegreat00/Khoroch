// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../theme/tokens.dart';

String greetingFor(DateTime now) {
  final h = now.hour;
  if (h < 5) return 'Still up';
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  if (h < 21) return 'Good evening';
  return 'Good night';
}

bool reducedMotion(BuildContext context) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false;

/// Container-transform-flavoured page route: the new screen grows
/// from 0.96 and fades in on the spatial spring (view transition),
/// exits faster on the accelerate curve. Reduced motion = fade.
class KPageRoute<T> extends PageRouteBuilder<T> {
  KPageRoute({required WidgetBuilder builder})
      : super(
          pageBuilder: (context, animation, secondary) => builder(context),
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 240),
          transitionsBuilder: (context, animation, secondary, child) {
            if (reducedMotion(context)) {
              return FadeTransition(opacity: animation, child: child);
            }
            final spatial = CurvedAnimation(
              parent: animation,
              curve: K.spring,
              reverseCurve: K.exit,
            );
            final effects = CurvedAnimation(
              parent: animation,
              curve: K.ease,
              reverseCurve: K.exit,
            );
            return FadeTransition(
              opacity: effects,
              child: ScaleTransition(
                scale: Tween(begin: 0.96, end: 1.0).animate(spatial),
                alignment: Alignment.bottomCenter,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.03),
                    end: Offset.zero,
                  ).animate(spatial),
                  child: child,
                ),
              ),
            );
          },
        );
}

/// Fade-up entrance: opacity (effects) + 14px rise (spatial),
/// staggered by [index] at 40ms, capped so the group lands inside
/// ~500ms. Plays once. Reduced motion = no entrance.
class FadeUp extends StatefulWidget {
  final Widget child;
  final int index;
  const FadeUp({super.key, required this.child, this.index = 0});

  @override
  State<FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<FadeUp> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: math.min(widget.index, 8) * 40);
    _timer = Timer(delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return widget.child;
    final spatial = CurvedAnimation(parent: _c, curve: K.spring);
    final effects = CurvedAnimation(parent: _c, curve: K.ease);
    return FadeTransition(
      opacity: effects,
      child: AnimatedBuilder(
        animation: spatial,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 14 * (1 - spatial.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Scale-in pop when [popped] flips true. Grows from 0.92, never 0.
class SpringPop extends StatelessWidget {
  final Widget child;
  final bool popped;
  final double scale;
  const SpringPop({
    super.key,
    required this.child,
    required this.popped,
    this.scale = 1.12,
  });

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return child;
    return AnimatedScale(
      scale: popped ? scale : 1.0,
      duration: K.med,
      curve: K.spring,
      child: child,
    );
  }
}

/// Press feedback: 0.97 in ~100ms, spring back. Never gates action.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const PressScale({super.key, required this.child, this.onTap});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = reducedMotion(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: (_down && !reduce) ? 0.97 : 1.0,
        duration: _down ? K.micro : const Duration(milliseconds: 200),
        curve: _down ? K.ease : K.spring,
        child: widget.child,
      ),
    );
  }
}

/// Odometer total: counts from previous value, tabular figures.
class AnimatedTaka extends StatefulWidget {
  final double value;
  final TextStyle? style;
  const AnimatedTaka({super.key, required this.value, this.style});

  @override
  State<AnimatedTaka> createState() => _AnimatedTakaState();
}

class _AnimatedTakaState extends State<AnimatedTaka> {
  double _from = 0;

  @override
  void didUpdateWidget(AnimatedTaka old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _from = old.value;
  }

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) {
      return Text(taka(widget.value), style: widget.style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: _from, end: widget.value),
      duration: const Duration(milliseconds: 550),
      curve: K.ease,
      builder: (context, v, _) => Text(taka(v), style: widget.style),
    );
  }
}

/// Money with a small subordinate ৳ and tabular digits.
class MoneyText extends StatelessWidget {
  final double amount;
  final TextStyle? style;
  const MoneyText(this.amount, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final s = style ?? Theme.of(context).textTheme.headlineSmall;
    final digits = taka(amount).replaceFirst('৳', '');
    return Text.rich(
      TextSpan(children: [
        TextSpan(
          text: '৳',
          style: s?.copyWith(fontSize: (s.fontSize ?? 17) * 0.62),
        ),
        TextSpan(text: digits, style: s),
      ]),
    );
  }
}

class ThinkingDots extends StatefulWidget {
  const ThinkingDots({super.key});

  @override
  State<ThinkingDots> createState() => _ThinkingDotsState();
}

class _ThinkingDotsState extends State<ThinkingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Transform.translate(
                offset: Offset(
                  0,
                  -3 *
                      math.max(0, math.sin((_c.value * 2 * math.pi) - i * 0.9)),
                ),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration:
                      BoxDecoration(color: ink.lime, shape: BoxShape.circle),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

void tapHaptic() => HapticFeedback.selectionClick();
