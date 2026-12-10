// ignore_for_file: type=lint
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';

/// Page transition: slide up a breath + fade + slight scale.
/// Nothing in this app just appears.
Route<T> fadeSlideRoute<T>(Widget page, {bool fullscreen = false}) {
  return PageRouteBuilder<T>(
    fullscreenDialog: fullscreen,
    transitionDuration: K.med,
    reverseTransitionDuration: K.fast,
    pageBuilder: (context, animation, secondary) => page,
    transitionsBuilder: (context, animation, secondary, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(parent: animation, curve: K.ease);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.045),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween(begin: 0.985, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Kinetic press: shrink on touch, small overshoot on release,
/// icon/label ride along. No ripple — Salman signature.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;
  final double shrink;
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.haptic = true,
    this.shrink = 0.96,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down && !reduce ? widget.shrink : 1.0,
        duration: _down ? K.micro : K.med,
        curve: _down ? K.ease : Curves.easeOutBack,
        child: AnimatedSlide(
          offset: _down && !reduce ? const Offset(0, 0.01) : Offset.zero,
          duration: K.micro,
          curve: K.ease,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Numbers tick to their new value — never an instant swap.
class AnimatedTaka extends StatelessWidget {
  final double value;
  final TextStyle style;
  final String Function(double) format;
  const AnimatedTaka({
    super.key,
    required this.value,
    required this.style,
    required this.format,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(format(value), style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: K.slower,
      curve: K.ease,
      builder: (context, v, child) => Text(format(v), style: style),
    );
  }
}

/// Headline letters rise in one by one.
class RevealText extends StatelessWidget {
  final String text;
  final TextStyle style;
  const RevealText({super.key, required this.text, required this.style});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(text, style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + text.length * 36),
      curve: K.ease,
      builder: (context, t, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            for (var i = 0; i < text.length; i++)
              Builder(builder: (context) {
                final start = text.isEmpty ? 0.0 : i / (text.length + 2);
                final local =
                    ((t - start) / 0.45).clamp(0.0, 1.0).toDouble();
                return Opacity(
                  opacity: local,
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - local)),
                    child: Text(text[i], style: style),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

/// List items stagger in with a soft settle.
class StaggerIn extends StatefulWidget {
  final int index;
  final Widget child;
  const StaggerIn({super.key, required this.index, required this.child});

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: K.med,
  );
  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: K.ease);
  late final Animation<Offset> _slide = Tween(
    begin: const Offset(0, 0.07),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _c, curve: K.ease));

  @override
  void initState() {
    super.initState();
    final delay =
        Duration(milliseconds: 45 * widget.index.clamp(0, 12).toInt());
    Future.delayed(delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// The bottom pill — primary action, thumb zone, every screen.
class BottomPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool busy;
  const BottomPill({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return PressScale(
      shrink: 0.97,
      onTap: busy ? null : onTap,
      child: AnimatedContainer(
        duration: K.fast,
        curve: K.ease,
        height: 60,
        decoration: BoxDecoration(
          color: ink.primary,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: ink.primary.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: K.fast,
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: anim,
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: busy
                  ? SizedBox(
                      key: const ValueKey('busy'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: ink.onPrimary,
                      ),
                    )
                  : Icon(icon,
                      key: ValueKey(icon),
                      color: ink.onPrimary,
                      size: 24),
            ),
            const SizedBox(width: K.s12),
            AnimatedSwitcher(
              duration: K.fast,
              child: Text(
                label,
                key: ValueKey(label),
                style: TextStyle(
                  color: ink.onPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Category/budget bar that grows, with a soft cap.
class GrowBar extends StatelessWidget {
  final double fraction;
  final Color color;
  final double height;
  const GrowBar({
    super.key,
    required this.fraction,
    required this.color,
    this.height = 7,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Container(
              height: height,
              decoration: BoxDecoration(
                color: ink.surface,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            AnimatedContainer(
              duration: K.slower,
              curve: K.ease,
              height: height,
              width: constraints.maxWidth *
                  fraction.clamp(0.0, 1.0).toDouble(),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Animated donut of category shares, centre label ticks.
class DonutChart extends StatelessWidget {
  final List<({double value, Color color})> slices;
  final double size;
  final Widget center;
  const DonutChart({
    super.key,
    required this.slices,
    required this.center,
    this.size = 168,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final total = slices.fold<double>(0, (s, e) => s + e.value);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: K.slower,
      curve: K.ease,
      builder: (context, t, child) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(size, size),
                painter: _DonutPainter(
                  slices: slices,
                  total: total,
                  progress: t,
                  track: ink.surface,
                ),
              ),
              Opacity(opacity: t, child: center),
            ],
          ),
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<({double value, Color color})> slices;
  final double total;
  final double progress;
  final Color track;
  _DonutPainter({
    required this.slices,
    required this.total,
    required this.progress,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.13;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    paint.color = track;
    canvas.drawArc(rect.deflate(stroke / 2), 0, math.pi * 2, false, paint);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (final slice in slices) {
      final sweep = (slice.value / total) * math.pi * 2 * progress;
      paint.color = slice.color;
      // Tiny gap between slices so colours read as separate inks.
      canvas.drawArc(rect.deflate(stroke / 2), start + 0.012,
          math.max(0, sweep - 0.024), false, paint);
      start += (slice.value / total) * math.pi * 2 * progress;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.slices != slices || old.total != total;
}

/// Seven day bars that grow in sequence; today is the loud one.
class WeekBars extends StatelessWidget {
  final List<({DateTime day, double total})> days;
  final String Function(double) format;
  const WeekBars({super.key, required this.days, required this.format});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final maxValue =
        days.fold<double>(0, (m, d) => math.max(m, d.total));
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return SizedBox(
      height: 148,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0) const SizedBox(width: K.s8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AnimatedSwitcher(
                    duration: K.fast,
                    child: Text(
                      days[i].total > 0 ? format(days[i].total) : '',
                      key: ValueKey(days[i].total),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: i == days.length - 1
                            ? ink.primary
                            : ink.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: K.s4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: 0,
                      end: maxValue <= 0
                          ? 0.04
                          : (days[i].total / maxValue)
                              .clamp(0.04, 1.0)
                              .toDouble(),
                    ),
                    duration: Duration(milliseconds: 500 + i * 70),
                    curve: K.ease,
                    builder: (context, v, child) => Container(
                      height: 88 * v,
                      decoration: BoxDecoration(
                        color: i == days.length - 1
                            ? ink.primary
                            : ink.surface2,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                          bottom: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: K.s8),
                  Text(
                    letters[days[i].day.weekday - 1],
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: i == days.length - 1
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: i == days.length - 1
                          ? ink.text
                          : ink.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Segmented control with a sliding indicator.
class Segmented<T> extends StatelessWidget {
  final List<({T value, String label})> options;
  final T selected;
  final ValueChanged<T> onChanged;
  const Segmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final index = options.indexWhere((o) => o.value == selected);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: K.med,
                curve: K.ease,
                left: w * (index < 0 ? 0 : index),
                width: w,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: ink.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final option in options)
                    Expanded(
                      child: PressScale(
                        shrink: 0.94,
                        onTap: () => onChanged(option.value),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          child: AnimatedDefaultTextStyle(
                            duration: K.fast,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: option.value == selected
                                  ? ink.onPrimary
                                  : ink.textMuted,
                            ),
                            child: Text(option.label),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Shimmering placeholder block for loading states.
class ShimmerBlock extends StatefulWidget {
  final double width;
  final double height;
  final double radius;
  const ShimmerBlock({
    super.key,
    required this.width,
    required this.height,
    this.radius = K.r12,
  });

  @override
  State<ShimmerBlock> createState() => _ShimmerBlockState();
}

class _ShimmerBlockState extends State<ShimmerBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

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
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Color.lerp(ink.surface, ink.surface2, _c.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Success check that draws itself.
class AnimatedCheck extends StatelessWidget {
  final double size;
  const AnimatedCheck({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: K.slow,
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(
        scale: 0.6 + 0.4 * t,
        child: Opacity(
          opacity: t.clamp(0.0, 1.0).toDouble(),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: ink.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded,
                color: ink.onPrimary, size: size * 0.52),
          ),
        ),
      ),
    );
  }
}

/// Three thinking dots for AI parsing.
class ThinkingDots extends StatefulWidget {
  final Color color;
  const ThinkingDots({super.key, required this.color});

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
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Transform.translate(
              offset: Offset(
                  0, -4 * math.sin((_c.value + i * 0.18) * math.pi * 2).abs()),
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
