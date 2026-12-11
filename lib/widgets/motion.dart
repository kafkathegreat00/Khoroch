// ignore_for_file: type=lint, deprecated_member_use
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

/// Page transition: subtle fade + small rise, spring settle, faster
/// on the way back. Motion shows where the page came from; nothing
/// just appears, nothing showboats.
class KPageRoute<T> extends PageRouteBuilder<T> {
  KPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 300),
          reverseTransitionDuration: const Duration(milliseconds: 200),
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
                  begin: const Offset(0, 0.03),
                  end: Offset.zero,
                ).animate(settle),
                child: child,
              ),
            );
          },
        );
}

/// Press = shrink to 0.97 in 100ms, no ripple. The whole app's
/// touch feel lives here.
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
        duration: K.micro,
        curve: Curves.easeOut,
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

/// A taka amount that counts to its new value. Standard size only —
/// the number is never the decoration.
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
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: widget.value),
      duration: const Duration(milliseconds: 600),
      curve: K.ease,
      builder: (context, v, _) {
        final text = widget.format != null
            ? widget.format!(v)
            : '৳${v.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
        return Text(text, style: widget.style);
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
                    curve: K.ease,
                    height: 8 + (maxV > 0 ? (days[i].total / maxV) * 110 : 8),
                    decoration: BoxDecoration(
                      color: selected == i
                          ? ink.primary
                          : (days[i].total > 0 ? ink.accent : ink.surface2),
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
                    color: ink.accent,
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
