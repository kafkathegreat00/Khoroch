// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/l10n.dart';
import '../theme/tokens.dart';

bool reducedMotion(BuildContext context) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false;

/// The app's spring: stiffness 190, damping 24 (ratio ~0.87) —
/// a hint of overshoot, settles in ~450ms, no wobble, no jank.
/// Every entrance runs this physics, not a cheap easing curve.
const khorochSpring = SpringDescription(
    mass: 1,
    stiffness: DTMotion.springStiffness,
    damping: DTMotion.springDamping);

/// Slightly softer spring for large surfaces (review card morph).
const khorochSpringSoft = SpringDescription(
    mass: 1,
    stiffness: DTMotion.springSoftStiffness,
    damping: DTMotion.springSoftDamping);

void runSpring(AnimationController c, {bool soft = false}) {
  c.animateWith(
      SpringSimulation(soft ? khorochSpringSoft : khorochSpring, 0, 1, 0));
}

/// Container-transform-flavoured page route: the new screen grows
/// from 0.96 and fades in on the spatial spring (view transition),
/// exits faster on the accelerate curve. Reduced motion = fade.
class KPageRoute<T> extends PageRouteBuilder<T> {
  KPageRoute({required WidgetBuilder builder})
      : super(
          pageBuilder: (context, animation, secondary) => builder(context),
          transitionDuration: DTMotion.page,
          reverseTransitionDuration: DTMotion.pageReverse,
          transitionsBuilder: (context, animation, secondary, child) {
            if (reducedMotion(context)) {
              return FadeTransition(opacity: animation, child: child);
            }
            final spatial = CurvedAnimation(
              parent: animation,
              curve: DTMotion.pageCurve,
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
                scale: Tween(begin: 0.97, end: 1.0).animate(spatial),
                alignment: Alignment.bottomCenter,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.025),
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
    duration: DTMotion.entrance,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final delay = Duration(
        milliseconds: math.min(widget.index, DTMotion.staggerCap) *
            DTMotion.stagger.inMilliseconds);
    _timer = Timer(delay, () {
      if (mounted) runSpring(_c, soft: true);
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
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Opacity(
          opacity: _c.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - _c.value)),
            // Spongy squash-and-stretch: spring overshoot
            // (value > 1) stretches past 1 then settles.
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.diagonal3Values(
                0.985 + 0.015 * _c.value,
                0.97 + 0.03 * _c.value,
                1,
              ),
              child: child,
            ),
          ),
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
    this.scale = 1.08,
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

/// Press feedback: squash to 0.94, spongy spring release with
/// overshoot. Never gates action.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const PressScale({super.key, required this.child, this.onTap});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, value: 1, lowerBound: 0.8, upperBound: 1.2);

  void _down() => _c.animateTo(DTMotion.pressScale,
      duration: const Duration(milliseconds: 90), curve: Curves.easeOutCubic);
  void _up() {
    // Spongy release: real spring with a little launch velocity,
    // overshoots past 1 a touch, then settles — no hard stop.
    _c.animateWith(SpringSimulation(khorochSpring, _c.value, 1, 1.6));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reducedMotion(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: reduce ? null : (_) => _down(),
      onTapUp: reduce ? null : (_) => _up(),
      onTapCancel: reduce ? null : _up,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Transform(
          alignment: Alignment.center,
          // Squash: vertical compresses more than horizontal.
          transform: Matrix4.diagonal3Values(
            _c.value,
            1 - (1 - _c.value) * 1.25,
            1,
          ),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Signature motion 1 — taka odometer: each digit rolls
/// vertically into place like a mechanical counter, tabular so
/// columns never jitter. One line, shrink-to-fit, never wraps.
class AnimatedTaka extends StatelessWidget {
  final double value;
  final TextStyle? style;
  const AnimatedTaka({super.key, required this.value, this.style});

  @override
  Widget build(BuildContext context) {
    final s = style?.copyWith(fontFeatures: K.tnum);
    final text = taka(value);
    if (reducedMotion(context)) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text, style: s, maxLines: 1, softWrap: false),
      );
    }
    final size = s?.fontSize ?? 56;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          for (var i = 0; i < text.length; i++)
            if (RegExp(r'[0-9০-৯]').hasMatch(text[i]))
              _RollingDigit(
                // Key by position from the right so units stay units
                // when the number grows a digit.
                key: ValueKey('digit-${text.length - i}'),
                digit: text[i],
                style: s,
                // Bangla digits need a taller slot or the
                // top of the glyph clips (v10.3.4).
                height: size * (L10n.bn ? 1.38 : 1.08),
              )
            else
              Text(text[i], style: s, maxLines: 1, softWrap: false),
        ],
      ),
    );
  }
}

class _RollingDigit extends StatelessWidget {
  final String digit;
  final TextStyle? style;
  final double height;
  const _RollingDigit(
      {super.key,
      required this.digit,
      required this.style,
      required this.height});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: SizedBox(
        height: height,
        child: AnimatedSwitcher(
          duration: DTMotion.slow,
          switchInCurve: DTMotion.pageCurve,
          switchOutCurve: K.exit,
          transitionBuilder: (child, animation) {
            final isNew = child.key == ValueKey(digit);
            return SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0, isNew ? 0.9 : -0.9),
                end: Offset.zero,
              ).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            );
          },
          child: Text(digit,
              key: ValueKey(digit), style: style, maxLines: 1, softWrap: false),
        ),
      ),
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
    final s = (style ?? Theme.of(context).textTheme.headlineSmall)
        ?.copyWith(fontFeatures: K.tnum);
    final digits = taka(amount).replaceFirst('৳', '');
    // Baseline-aligned small ৳, tabular digits, one line that
    // shrinks instead of wrapping — amounts always align.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text.rich(
        TextSpan(children: [
          TextSpan(
            text: '৳',
            style: s?.copyWith(fontSize: (s.fontSize ?? 17) * 0.62),
          ),
          TextSpan(text: digits, style: s),
        ]),
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.right,
      ),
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
    duration: DTMotion.thinking,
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

/// Scale-in entrance (0.92 -> 1 on the spatial spring) with fade.
/// For tiles/cards that should pop, not rise.
class ScaleIn extends StatefulWidget {
  final Widget child;
  final int index;
  const ScaleIn({super.key, required this.child, this.index = 0});
  @override
  State<ScaleIn> createState() => _ScaleInState();
}

class _ScaleInState extends State<ScaleIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: DTMotion.scaleIn);
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer(
        Duration(
            milliseconds: math.min(widget.index, 10) * DTMotion.staggerFastMs),
        () {
      if (mounted) runSpring(_c);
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
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: _c.value.clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(
            0.96 + 0.04 * _c.value,
            0.94 + 0.06 * _c.value,
            1,
          ),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// v10 performance: no infinite pulse animation (it kept the
/// compositor busy forever on Helio 150). Static child; press and
/// entrance motion still give life.
class Pulse extends StatelessWidget {
  final Widget child;
  const Pulse({super.key, required this.child});
  @override
  Widget build(BuildContext context) => child;
}

/// Halka float vibe: gentle 3px bob for floating elements.
/// Transform-only + RepaintBoundary, so it stays smooth.
class Floaty extends StatefulWidget {
  final Widget child;
  final double phase;
  const Floaty({super.key, required this.child, this.phase = 0});
  @override
  State<Floaty> createState() => _FloatyState();
}

class _FloatyState extends State<Floaty> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3400))
    ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Transform.translate(
          offset:
              Offset(0, 2 * math.sin((_c.value + widget.phase) * 2 * math.pi)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Playful wordmark (v10.3.3, Salman): tapping bounces the
/// letters one by one, left to right — each letter hops up
/// with a spongy squash-stretch and a tiny alternating tilt,
/// staggered so the bounce travels across the word. Layout
/// never moves (transform-only), reduced motion = no bounce.
class BouncingLetters extends StatefulWidget {
  final String text;
  final TextStyle style;

  /// Colour for the LAST letter (the orange O in BAKSHO,
  /// like Salman's logo reference). Null = all one colour.
  final Color? accentColor;
  const BouncingLetters(this.text,
      {super.key, required this.style, this.accentColor});

  @override
  State<BouncingLetters> createState() => _BouncingLettersState();
}

class _BouncingLettersState extends State<BouncingLetters>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _bounce() {
    tapHaptic();
    if (reducedMotion(context)) return;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final letters = widget.text.split('');
    return Semantics(
      button: true,
      label: widget.text,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _bounce,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              for (var i = 0; i < letters.length; i++)
                _letter(letters[i], i, letters.length),
            ],
          ),
        ),
      ),
    );
  }

  Widget _letter(String letter, int i, int count) {
    // Each letter gets its own slice of the timeline:
    // starts staggered, hops on a sine arc (up, then land).
    final start = count <= 1 ? 0.0 : i * 0.62 / (count - 1) * 0.62;
    final t = ((_c.value - start) / 0.38).clamp(0.0, 1.0);
    final hop = math.sin(t * math.pi); // 0 -> 1 -> 0
    final size = widget.style.fontSize ?? 42;
    return Transform.translate(
      offset: Offset(0, -size * 0.30 * hop),
      child: Transform.rotate(
        angle: (i.isEven ? -1 : 1) * 0.05 * hop,
        child: Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(
            1 - 0.06 * hop,
            1 + 0.14 * hop,
            1,
          ),
          child: Text(letter,
              key: ValueKey('wordmark-letter-$i'),
              style: i == count - 1 && widget.accentColor != null
                  ? widget.style.copyWith(color: widget.accentColor)
                  : widget.style,
              maxLines: 1,
              softWrap: false),
        ),
      ),
    );
  }
}
