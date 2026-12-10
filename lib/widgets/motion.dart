// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart'
    show SpringDescription, SpringSimulation;
import 'package:flutter/services.dart';

import '../theme/tokens.dart';
import 'salu_icons.dart';

double _clamp01(double v) => v.clamp(0.0, 1.0).toDouble();

/// Page transition: fade + rise 24px + scale from 0.98, spring
/// settle, faster on the way back. Motion shows where the page
/// came from; nothing just appears.
class KPageRoute<T> extends PageRouteBuilder<T> {
  KPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 320),
          reverseTransitionDuration: const Duration(milliseconds: 200),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondary, child) {
            if (MediaQuery.disableAnimationsOf(context)) return child;
            final settle = CurvedAnimation(
              parent: animation,
              curve: K.spring,
              reverseCurve: K.ease,
            );
            final fade = CurvedAnimation(
              parent: animation,
              curve: const Interval(0, 0.65, curve: K.ease),
              reverseCurve: K.ease,
            );
            return FadeTransition(
              opacity: fade,
              child: AnimatedBuilder(
                animation: settle,
                builder: (context, child) {
                  final t = settle.value;
                  return Transform.translate(
                    offset: Offset(0, 24 * (1 - t)),
                    child: Transform.scale(
                      scale: 0.98 + 0.02 * t,
                      child: child,
                    ),
                  );
                },
                child: child,
              ),
            );
          },
        );
}

/// Kept for existing call sites; same motion as [KPageRoute].
Route<T> fadeSlideRoute<T>(Widget page, {bool fullscreen = false}) {
  return PageRouteBuilder<T>(
    fullscreenDialog: fullscreen,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, animation, secondary) => page,
    transitionsBuilder: (context, animation, secondary, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final settle = CurvedAnimation(
        parent: animation,
        curve: K.spring,
        reverseCurve: K.ease,
      );
      final fade = CurvedAnimation(
        parent: animation,
        curve: const Interval(0, 0.65, curve: K.ease),
        reverseCurve: K.ease,
      );
      return FadeTransition(
        opacity: fade,
        child: AnimatedBuilder(
          animation: settle,
          builder: (context, child) {
            final t = settle.value;
            return Transform.translate(
              offset: Offset(0, 24 * (1 - t)),
              child: Transform.scale(
                scale: 0.98 + 0.02 * t,
                child: child,
              ),
            );
          },
          child: child,
        ),
      );
    },
  );
}

/// Kinetic press: a real spring simulation, so grabbing, releasing
/// and re-grabbing mid-motion all stay interruptible and carry
/// velocity. Press shrinks + sinks a breath; release overshoots
/// a whisper past 1 and settles. No ripple — Salman signature.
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

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  // Unbounded: the release spring overshoots past 1 on purpose.
  late final AnimationController _c =
      AnimationController.unbounded(vsync: this, value: 1);

  // Stiff and near-critical going down (instant, no wobble);
  // softer coming back so the release breathes.
  static final _downSpring =
      SpringDescription(mass: 1, stiffness: 620, damping: 38);
  static final _upSpring =
      SpringDescription(mass: 1, stiffness: 380, damping: 24);

  void _animateTo(double target, SpringDescription spring) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = target;
      return;
    }
    _c.animateWith(
      SpringSimulation(spring, _c.value, target, _c.velocity),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled
          ? (_) => _animateTo(widget.shrink, _downSpring)
          : null,
      onTapUp: enabled ? (_) => _animateTo(1, _upSpring) : null,
      onTapCancel: enabled ? () => _animateTo(1, _upSpring) : null,
      onTap: enabled
          ? () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final scale = _c.value;
          // Sink while pressed, lift a hair on overshoot.
          final sink = (1 - scale) * 36;
          return Transform.translate(
            offset: Offset(0, sink.clamp(-1.5, 3.0).toDouble()),
            child: Transform.scale(scale: scale, child: child),
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Numbers tick to their new value — never an instant swap.
/// Tabular figures so digits don't jitter sideways while counting,
/// and the whole figure rises a breath as it lands.
class AnimatedTaka extends StatefulWidget {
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
  State<AnimatedTaka> createState() => _AnimatedTakaState();
}

class _AnimatedTakaState extends State<AnimatedTaka>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late double _from = 0;
  late double _to = widget.value;

  double get _display {
    final t = K.ease.transform(_c.value);
    return _from + (_to - _from) * t;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _from = _to;
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    });
  }

  @override
  void didUpdateWidget(AnimatedTaka old) {
    super.didUpdateWidget(old);
    if (widget.value != _to) {
      _from = _display; // interruptible: retarget from mid-count
      _to = widget.value;
      if (MediaQuery.disableAnimationsOf(context)) {
        _from = _to;
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style.copyWith(
      fontFeatures: const [ui.FontFeature.tabularFigures()],
    );
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = K.ease.transform(_c.value);
        return Opacity(
          opacity: 0.7 + 0.3 * t,
          child: Transform.translate(
            offset: Offset(0, 3 * (1 - t)),
            child: Text(widget.format(_display), style: style),
          ),
        );
      },
    );
  }
}

/// Headline letters rise in one by one, each on the long settle.
class RevealText extends StatelessWidget {
  final String text;
  final TextStyle style;
  const RevealText({super.key, required this.text, required this.style});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(text, style: style);
    }
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 380 + text.length * 30),
          curve: Curves.linear,
          builder: (context, t, child) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                for (var i = 0; i < text.length; i++)
                  Builder(builder: (context) {
                    final start =
                        text.isEmpty ? 0.0 : i / (text.length + 3);
                    final local = K.ease.transform(
                      _clamp01((t - start) / 0.5),
                    );
                    return Opacity(
                      opacity: local,
                      child: Transform.translate(
                        offset: Offset(0, 16 * (1 - local)),
                        child: Text(
                          text[i] == ' ' ? '\u00A0' : text[i],
                          style: style,
                        ),
                      ),
                    );
                  }),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One-shot entrance: fade + rise + scale from 0.98, 40ms apart.
/// Runs once on mount; rebuilds never replay it.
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
    duration: const Duration(milliseconds: 420),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final delay =
        Duration(milliseconds: 40 * widget.index.clamp(0, 12).toInt());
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
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final fade = K.ease.transform(_c.value);
        final settle = K.spring.transform(_c.value);
        return Opacity(
          opacity: fade,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - settle)),
            child: Transform.scale(
              scale: 0.98 + 0.02 * settle,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Gentle one-shot fade + rise for blocks that aren't in a list.
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final Duration delay;
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    const base = 420;
    final total = base + delay.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay.inMilliseconds / total, 1, curve: K.ease),
      builder: (context, t, child) => Opacity(
        opacity: _clamp01(t),
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// The bottom pill — primary action, thumb zone, every screen.
/// Kinetic: icon leans into the press, shadow tightens, and the
/// busy state morphs the icon into thinking dots in place.
class BottomPill extends StatefulWidget {
  final String label;
  final SaluIconKind icon;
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
  State<BottomPill> createState() => _BottomPillState();
}

class _BottomPillState extends State<BottomPill> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final enabled = widget.onTap != null && !widget.busy;
    final dimmed = widget.onTap == null && !widget.busy;
    final fg = dimmed ? ink.textMuted : ink.onPrimary;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: Listener(
        onPointerDown: enabled ? (_) => setState(() => _down = true) : null,
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: PressScale(
          shrink: 0.97,
          onTap: enabled ? widget.onTap : null,
          child: AnimatedContainer(
            duration: K.fast,
            curve: K.ease,
            height: 60,
            decoration: BoxDecoration(
              color: dimmed ? ink.surface2 : ink.primary,
              borderRadius: BorderRadius.circular(999),
              boxShadow: dimmed
                  ? const []
                  : [
                      BoxShadow(
                        color: ink.primary.withValues(alpha: 0.30),
                        blurRadius: _down ? 10 : 20,
                        offset: Offset(0, _down ? 4 : 9),
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Stack(
                children: [
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: K.s24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSlide(
                  offset: _down ? const Offset(0.22, 0) : Offset.zero,
                  duration: K.micro,
                  curve: K.ease,
                  child: AnimatedSwitcher(
                    duration: K.fast,
                    // ease, not spring: this curve also drives the
                    // fade, and spring overshoots past opacity 1.
                    switchInCurve: K.ease,
                    switchOutCurve: K.ease,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.7, end: 1.0).animate(anim),
                        child: child,
                      ),
                    ),
                    child: widget.busy
                        ? SizedBox(
                            key: const ValueKey('busy'),
                            width: 24,
                            height: 24,
                            child: Center(
                              child: ThinkingDots(color: ink.onPrimary),
                            ),
                          )
                        : SaluIcon(
                            widget.icon,
                            key: ValueKey(widget.icon),
                            color: fg,
                            size: 24,
                          ),
                  ),
                ),
                const SizedBox(width: K.s12),
                Flexible(
                  child: AnimatedSwitcher(
                    duration: K.fast,
                    switchInCurve: K.ease,
                    switchOutCurve: K.ease,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.25),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Text(
                      widget.label,
                      key: ValueKey(widget.label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
                      ],
                    ),
                  ),
                  if (widget.busy)
                    Positioned.fill(
                      child: ProgressSweep(color: ink.accent),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Category/budget bar that grows with a spring settle.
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
    final reduce = MediaQuery.disableAnimationsOf(context);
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
            TweenAnimationBuilder<double>(
              tween: Tween(end: fraction.clamp(0.0, 1.0).toDouble()),
              duration: reduce ? Duration.zero : K.slower,
              curve: K.spring,
              builder: (context, v, child) {
                final w = constraints.maxWidth * _clamp01(v);
                return Container(
                  height: height,
                  width: v <= 0 ? 0 : math.max(w, height),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// Animated donut of category shares. Sweeps in once with rounded
/// caps and a hairline gap between inks; later changes morph the
/// slices instead of re-sweeping.
class DonutChart extends StatefulWidget {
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
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: K.slower,
  );
  late List<({double value, Color color})> _from = widget.slices;
  late List<({double value, Color color})> _to = widget.slices;
  bool _sweeping = true;

  List<({double value, Color color})> _current() {
    final t = K.ease.transform(_c.value);
    final length = math.max(_from.length, _to.length);
    return [
      for (var i = 0; i < length; i++)
        (
          value: _lerpValue(i, t),
          color: _lerpColor(i, t),
        ),
    ];
  }

  double _lerpValue(int i, double t) {
    final a = i < _from.length ? _from[i].value : 0.0;
    final b = i < _to.length ? _to[i].value : 0.0;
    return a + (b - a) * t;
  }

  Color _lerpColor(int i, double t) {
    final a = i < _from.length
        ? _from[i].color
        : (i < _to.length ? _to[i].color : Colors.transparent);
    final b = i < _to.length ? _to[i].color : a;
    return Color.lerp(a, b, t) ?? b;
  }

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void didUpdateWidget(DonutChart old) {
    super.didUpdateWidget(old);
    if (widget.slices != _to) {
      _from = _current();
      _to = widget.slices;
      _sweeping = false;
      if (MediaQuery.disableAnimationsOf(context)) {
        _from = _to;
        _c.value = 1;
      } else {
        _c
          ..duration = K.slow
          ..forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = reduce ? 1.0 : K.ease.transform(_c.value);
        final slices = reduce ? widget.slices : _current();
        final total = slices.fold<double>(0, (s, e) => s + e.value);
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _DonutPainter(
                  slices: slices,
                  total: total,
                  progress: _sweeping ? t : 1,
                  track: ink.surface,
                ),
              ),
              Opacity(
                opacity: _sweeping ? t : 1,
                child: Transform.scale(
                  scale: _sweeping ? 0.96 + 0.04 * t : 1,
                  child: widget.center,
                ),
              ),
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
    final stroke = size.width * 0.125;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    paint.color = track;
    canvas.drawArc(rect.deflate(stroke / 2), 0, math.pi * 2, false, paint);
    if (total <= 0) return;
    final visible = slices.where((s) => s.value > 0).toList();
    var start = -math.pi / 2;
    for (final slice in visible) {
      final share = slice.value / total;
      final sweep = share * math.pi * 2 * _clamp01(progress);
      // Hairline gap so colours read as separate inks; a lone
      // slice closes the ring with no gap and no cap seam.
      final gap = visible.length > 1 ? 0.035 : 0.0;
      paint.color = slice.color;
      if (sweep > gap) {
        canvas.drawArc(
          rect.deflate(stroke / 2),
          start + gap / 2,
          sweep - gap,
          false,
          paint,
        );
      }
      start += share * math.pi * 2 * _clamp01(progress);
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress ||
      old.slices != slices ||
      old.total != total ||
      old.track != track;
}

/// Seven day bars that grow in sequence with a spring settle;
/// today is the marigold one — the single loud mark in the chart.
class WeekBars extends StatelessWidget {
  final List<({DateTime day, double total})> days;
  final String Function(double) format;
  const WeekBars({super.key, required this.days, required this.format});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final maxValue = days.fold<double>(0, (m, d) => math.max(m, d.total));
    final now = DateTime.now();
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return SizedBox(
      height: 148,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0) const SizedBox(width: K.s8),
            Expanded(
              child: Builder(builder: (context) {
                final day = days[i].day;
                final isToday = day.year == now.year &&
                    day.month == now.month &&
                    day.day == now.day;
                final target = maxValue <= 0
                    ? 0.0
                    : (days[i].total / maxValue).clamp(0.0, 1.0).toDouble();
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AnimatedSwitcher(
                      duration: K.fast,
                      child: Text(
                        days[i].total > 0 ? format(days[i].total) : '',
                        key: ValueKey(days[i].total),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          fontWeight:
                              isToday ? FontWeight.w800 : FontWeight.w600,
                          color: isToday ? ink.text : ink.textMuted,
                          fontFeatures: const [
                            ui.FontFeature.tabularFigures()
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: K.s4),
                    SizedBox(
                      height: 88,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: target),
                          duration: reduce
                              ? Duration.zero
                              : Duration(milliseconds: 550 + i * 45),
                          curve: K.spring,
                          builder: (context, v, child) => Container(
                            height: math.max(4, 88 * _clamp01(v)),
                            decoration: BoxDecoration(
                              color: isToday
                                  ? ink.accent
                                  : (days[i].total > 0
                                      ? ink.surface2
                                      : ink.surface),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                                bottom: Radius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: K.s8),
                    Text(
                      letters[day.weekday - 1],
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight:
                            isToday ? FontWeight.w800 : FontWeight.w600,
                        color: isToday ? ink.text : ink.textMuted,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}

/// Segmented control: a quiet track, one raised thumb that
/// springs between options. Selection, not primary action —
/// so no primary colour here.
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final index = options.indexWhere((o) => o.value == selected);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ink.line),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: K.med,
                curve: K.spring,
                left: w * (index < 0 ? 0 : index),
                width: w,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: dark ? ink.surface2 : ink.bg,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: ink.text.withValues(alpha: 0.10),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final option in options)
                    Expanded(
                      child: PressScale(
                        shrink: 0.96,
                        onTap: () => onChanged(option.value),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          child: AnimatedDefaultTextStyle(
                            duration: K.fast,
                            curve: K.ease,
                            style: TextStyle(
                              fontWeight: option.value == selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              fontSize: 14,
                              letterSpacing: -0.1,
                              color: option.value == selected
                                  ? ink.text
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

/// Shimmering placeholder block — a light sweep, not a pulse,
/// so loading reads as paper being scanned, not blinking.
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
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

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
      builder: (context, _) {
        final t = _c.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.6 + 3.2 * t, 0),
              end: Alignment(-0.6 + 3.2 * t, 0),
              colors: [ink.surface, ink.surface2, ink.surface],
            ),
          ),
        );
      },
    );
  }
}

/// Success check that draws itself inside a springing disc.
class AnimatedCheck extends StatelessWidget {
  final double size;
  const AnimatedCheck({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduce ? Duration.zero : K.slow,
      curve: Curves.linear,
      builder: (context, t, child) {
        final pop = K.spring.transform(_clamp01(t / 0.7));
        final draw = K.ease.transform(_clamp01((t - 0.3) / 0.6));
        return Transform.scale(
          scale: 0.6 + 0.4 * pop,
          child: Opacity(
            opacity: _clamp01(t * 2),
            child: CustomPaint(
              size: Size(size, size),
              painter: _CheckPainter(
                progress: draw,
                disc: ink.primary,
                stroke: ink.onPrimary,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double progress;
  final Color disc;
  final Color stroke;
  _CheckPainter({
    required this.progress,
    required this.disc,
    required this.stroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      size.width / 2,
      Paint()..color = disc,
    );
    if (progress <= 0) return;
    final path = Path()
      ..moveTo(size.width * 0.30, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.66)
      ..lineTo(size.width * 0.71, size.height * 0.36);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = stroke;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * _clamp01(progress)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.progress != progress || old.disc != disc || old.stroke != stroke;
}

/// Three thinking dots for AI parsing — a soft wave of lift,
/// scale and opacity, felt more than seen.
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
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Builder(builder: (context) {
              final wave = reduce
                  ? 0.5
                  : (math.sin((_c.value - i * 0.16) * math.pi * 2) + 1) / 2;
              return Transform.translate(
                offset: Offset(0, -3.5 * wave),
                child: Transform.scale(
                  scale: 0.8 + 0.25 * wave,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: widget.color
                          .withValues(alpha: 0.45 + 0.55 * wave),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

/// Indeterminate progress sweep that lives inside a busy button:
/// a marigold light travels the pill while work happens, so the
/// button itself shows progress — no spinner parked on top.
class ProgressSweep extends StatefulWidget {
  final Color color;
  const ProgressSweep({super.key, required this.color});

  @override
  State<ProgressSweep> createState() => _ProgressSweepState();
}

class _ProgressSweepState extends State<ProgressSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        // Ease the travel: slow at the edges, quick through middle.
        final t = K.ease.transform(_c.value);
        return LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final barW = w * 0.38;
            return Stack(
              children: [
                Positioned(
                  left: -barW + (w + barW) * t,
                  bottom: 0,
                  width: barW,
                  height: 3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: [
                          widget.color.withValues(alpha: 0),
                          widget.color,
                          widget.color.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Splash motion-graphic: the category inks arrive one by one,
/// pop with a spring, and settle into a quiet row — the app's
/// colour language introducing itself before any words.
class InkDotsArrival extends StatelessWidget {
  final List<Color> colors;
  const InkDotsArrival({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < colors.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: reduce ? 1 : 950),
            curve: Curves.linear,
            builder: (context, t, child) {
              final local =
                  ((t - i * 0.09) / 0.55).clamp(0.0, 1.0).toDouble();
              final pop = K.spring.transform(local);
              return Opacity(
                opacity: _clamp01(local * 1.6),
                child: Transform.translate(
                  offset: Offset(0, 16 * (1 - pop)),
                  child: Transform.scale(scale: pop, child: child),
                ),
              );
            },
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: colors[i],
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
