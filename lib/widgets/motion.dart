// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';
import 'app_icons.dart';

double _clamp01(double v) => v.clamp(0.0, 1.0).toDouble();

/// Time-aware greeting — pure, tested in test/v61_standard_test.dart.
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 12) return 'Good morning';
  if (h >= 12 && h < 17) return 'Good afternoon';
  if (h >= 17 && h < 21) return 'Good evening';
  return 'Good night';
}

/// Page transition: the new page springs in — a visible rise
/// (6% of the screen) and a whisper of scale, settling on the
/// spring; the old page fades behind it. Motion shows where the
/// page came from; nothing just appears, nothing showboats.
class KPageRoute<T> extends PageRouteBuilder<T> {
  KPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 280),
          reverseTransitionDuration: const Duration(milliseconds: 220),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondary, child) {
            if (MediaQuery.disableAnimationsOf(context)) return child;
            final settle = CurvedAnimation(
              parent: animation,
              curve: K.spring,
            );
            final fade = CurvedAnimation(
              parent: animation,
              curve: K.ease,
            );
            return FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.06),
                  end: Offset.zero,
                ).animate(settle),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.98, end: 1.0).animate(settle),
                  child: child,
                ),
              ),
            );
          },
        );
}

/// Entrance animation: the iOS spring way in — fades in while
/// rising 12px and settling on the spring, after a short stagger
/// delay. One widget per section/row, each with its own delay, so
/// a screen arrives in a wave instead of all at once. Keyed by
/// the caller (e.g. the expense id) so it plays once on mount
/// and never replays on rebuilds. Interruptible by design: the
/// controller simply finishes wherever it is.
class SpringFadeIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  const SpringFadeIn(
      {super.key, required this.child, this.delay = Duration.zero});

  @override
  State<SpringFadeIn> createState() => _SpringFadeInState();
}

class _SpringFadeInState extends State<SpringFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      // Cancelled in dispose: a row that scrolls off before its
      // stagger delay fires must not leave a timer behind.
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final slide = CurvedAnimation(parent: _c, curve: K.spring);
    final fade = CurvedAnimation(parent: _c, curve: K.ease);
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(slide),
        child: widget.child,
      ),
    );
  }
}

/// A spring pop for icons and small targets: scale 1 -> 1.12
/// (or any [scale]) on the spring, back the same way. Used for
/// the active tab icon and the AI toggle, so a tap is felt.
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
    return AnimatedScale(
      scale: popped ? scale : 1.0,
      duration: const Duration(milliseconds: 250),
      curve: K.spring,
      child: child,
    );
  }
}

/// Press = shrink to 0.97 on the spring in 120ms, no ripple.
/// The whole app's touch feel lives here: the press has weight,
/// the release settles with a whisper of overshoot instead of
/// snapping back flat.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  double _s = 1;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _s = widget.scale),
      onTapUp: (_) => setState(() => _s = 1),
      onTapCancel: () => setState(() => _s = 1),
      child: AnimatedScale(
        scale: _s,
        duration: const Duration(milliseconds: 120),
        curve: K.spring,
        child: widget.child,
      ),
    );
  }
}

/// Standard iOS section header: 13pt uppercase grey caption above
/// a grouped card. One style, every screen.
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(K.s16, K.s24, K.s16, K.s8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: ink.textMuted,
            ),
      ),
    );
  }
}

/// Section header with an optional trailing action — the
/// "Recent" header with its "See all" button. Same 13pt
/// uppercase grey caption, same spacing as SectionLabel.
class SectionHeader extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionHeader(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(K.s16, K.s24, K.s16, K.s8),
      child: Row(
        children: [
          Text(
            text.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ink.textMuted,
                ),
          ),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Standard grouped white card: 16px radius, no shadow, children
/// separated by one inset divider. The app's one list container.
class GroupCard extends StatelessWidget {
  final List<Widget> children;
  const GroupCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: K.s16),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(K.r16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 0,
                color: ink.line,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A taka amount that counts to its new value — like an
/// odometer. It always starts from the value it showed before,
/// never from zero, so adding an expense visibly rolls the
/// total up. On a change it also gives one small spring pop
/// (1.04 -> 1.0), so the eye catches the new total.
class AnimatedTaka extends StatefulWidget {
  final double value;
  final TextStyle? style;
  final String Function(double)? format;
  const AnimatedTaka({
    super.key,
    required this.value,
    this.style,
    this.format,
  });

  @override
  State<AnimatedTaka> createState() => _AnimatedTakaState();
}

class _AnimatedTakaState extends State<AnimatedTaka> {
  double _from = 0;

  @override
  void didUpdateWidget(AnimatedTaka oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _from = oldWidget.value;
  }

  String _text(double v) {
    if (widget.format != null) return widget.format!(v);
    return '৳${v.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: _from, end: widget.value),
      duration: const Duration(milliseconds: 600),
      curve: K.ease,
      builder: (context, v, _) {
        return TweenAnimationBuilder<double>(
          // A new value remounts the pop, so it plays once per change.
          key: ValueKey(widget.value),
          tween: Tween(begin: 1.04, end: 1.0),
          duration: const Duration(milliseconds: 250),
          curve: K.spring,
          builder: (context, s, __) => Transform.scale(
              scale: s, child: Text(_text(v), style: widget.style)),
        );
      },
    );
  }
}

/// The bottom pill: full-width primary action in the thumb zone.
/// One primary action per screen, always labelled, always here.
class BottomPill extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool enabled;
  const BottomPill({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, K.s16),
        child: PressScale(
          onTap: enabled ? onPressed : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                color: ink.primary,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    AppIcon(icon!, size: 20, color: ink.onPrimary),
                    const SizedBox(width: K.s8),
                  ],
                  Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: ink.onPrimary,
                      fontSize: 17,
                    ),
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

/// Donut chart that draws itself on, one segment at a time.
class DonutChart extends StatefulWidget {
  final List<({String label, double value, Color color})> slices;
  final double size;
  final double thickness;
  final Widget? center;
  const DonutChart({
    super.key,
    required this.slices,
    this.size = 220,
    this.thickness = 26,
    this.center,
  });

  @override
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(widget.size, widget.size),
              painter: _DonutPainter(
                slices: widget.slices,
                progress: K.ease.transform(_c.value),
                thickness: widget.thickness,
              ),
            ),
            if (widget.center != null) widget.center!,
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<({String label, double value, Color color})> slices;
  final double progress;
  final double thickness;
  const _DonutPainter({
    required this.slices,
    required this.progress,
    required this.thickness,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, e) => s + e.value);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - thickness / 2;
    var start = -math.pi / 2;
    for (final s in slices) {
      final sweep = (s.value / total) * math.pi * 2 * progress;
      final paint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        paint,
      );
      start += (s.value / total) * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.slices != slices;
}

/// Week bars — standard chart in a card. Tappable bars highlight
/// one day.
class WeekBars extends StatelessWidget {
  final List<({DateTime day, double total})> days;
  final int? selected;
  final ValueChanged<int>? onSelect;
  const WeekBars({
    super.key,
    required this.days,
    this.selected,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final maxV = days.fold<double>(0, (m, d) => math.max(m, d.total));
    const labels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < days.length; i++)
          Expanded(
            child: PressScale(
              onTap: onSelect == null ? null : () => onSelect!(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: K.med,
                    curve: K.spring,
                    height: 8 + (maxV > 0 ? (days[i].total / maxV) * 110 : 8),
                    decoration: BoxDecoration(
                      color: selected == i
                          ? ink.primary
                          : (days[i].total > 0 ? ink.lime : ink.surface2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: K.s8),
                  Text(
                    labels[days[i].day.weekday % 7],
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: selected == i ? ink.text : ink.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// iOS segmented control — sliding pill indicator.
class Segmented<T> extends StatelessWidget {
  final List<(T, String)> options;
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
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: ink.surface2,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (value, label) in options)
            PressScale(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(value);
              },
              child: AnimatedContainer(
                duration: K.fast,
                curve: K.ease,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: value == selected ? ink.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: value == selected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: value == selected ? ink.text : ink.textMuted,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Three dots that think — the AI is working.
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
              child: Opacity(
                opacity: 0.35 + 0.65 * _clamp01(1 - ((_c.value * 3 - i).abs())),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: ink.lime,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
