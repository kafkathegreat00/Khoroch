// ignore_for_file: type=lint, deprecated_member_use
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../theme/tokens.dart';
import 'app_icons.dart';
import 'motion.dart';

double budgetPercent(double spent, double budget) =>
    budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0);

/// Monday-first grid cells for [month]; null = blank leading cell.
List<DateTime?> monthGrid(DateTime month) {
  final first = DateTime(month.year, month.month, 1);
  final days = DateTime(month.year, month.month + 1, 0).day;
  final lead = first.weekday - 1; // Mon=1
  return [
    for (var i = 0; i < lead; i++) null,
    for (var d = 1; d <= days; d++) DateTime(month.year, month.month, d),
  ];
}

/// Small "NEW" label so Salman can see what is new in a build.
class NewBadge extends StatelessWidget {
  const NewBadge({super.key});
  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: ink.lime,
        borderRadius: BorderRadius.circular(DTRadius.pill),
      ),
      child: Text(
        'NEW',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: ink.onLime,
              fontSize: DTFontSize.micro,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final bool isNew;
  const SectionHeader(this.title,
      {super.key, this.trailing, this.isNew = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(K.margin, K.s24, K.margin, K.s12),
      child: Row(
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          if (isNew) ...[const SizedBox(width: DTSpacing.sm), const NewBadge()],
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Signature motion 3 — the geometric background reacts: shapes
/// parallax slowly against scroll, and a coral ring ripples out
/// when an expense is saved. Static otherwise (no repaint jank).
final ValueNotifier<double> geoScroll = ValueNotifier(0);
final ValueNotifier<int> geoPulse = ValueNotifier(0);
void triggerGeoPulse() => geoPulse.value++;

class GeometricBackground extends StatefulWidget {
  const GeometricBackground({super.key});
  @override
  State<GeometricBackground> createState() => _GeometricBackgroundState();
}

class _GeometricBackgroundState extends State<GeometricBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: DTMotion.ripple);
  int _seenPulse = geoPulse.value;

  void _onPulse() {
    if (geoPulse.value != _seenPulse) {
      _seenPulse = geoPulse.value;
      if (!reducedMotion(context)) _pulse.forward(from: 0);
    }
  }

  @override
  void initState() {
    super.initState();
    geoPulse.addListener(_onPulse);
  }

  @override
  void dispose() {
    geoPulse.removeListener(_onPulse);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([geoScroll, _pulse]),
          builder: (context, _) => CustomPaint(
            painter: _GeoPainter(
              ink,
              parallax: (geoScroll.value * 0.08) % 68,
              pulse: Curves.easeOutCubic.transform(_pulse.value),
              pulsing: _pulse.isAnimating,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _GeoPainter extends CustomPainter {
  final InkTone ink;
  final double parallax;
  final double pulse;
  final bool pulsing;
  _GeoPainter(this.ink,
      {required this.parallax, required this.pulse, required this.pulsing});

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = ink.forest.withValues(alpha: 0.07);
    for (double x = 18; x < size.width; x += 34) {
      for (double y = 18 - parallax; y < size.height; y += 34) {
        canvas.drawCircle(Offset(x, y), 1.6, dot);
      }
    }
    final line = Paint()
      ..color = ink.forest.withValues(alpha: 0.04)
      ..strokeWidth = 1;
    for (double i = -size.height; i < size.width; i += 72) {
      canvas.drawLine(Offset(i, size.height), Offset(i + size.height, 0), line);
    }
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = ink.lime.withValues(alpha: 0.28);
    canvas.drawCircle(Offset(size.width - 34, 110 - parallax), 54, ring);
    canvas.drawCircle(
        Offset(size.width - 34, 110 - parallax),
        34,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = ink.forest.withValues(alpha: 0.14));
    final tri = Path()
      ..moveTo(26, 230 - parallax)
      ..lineTo(66, 298 - parallax)
      ..lineTo(-8, 298 - parallax)
      ..close();
    canvas.drawPath(
        tri,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = ink.mint.withValues(alpha: 0.30));
    canvas.drawCircle(
        Offset(44, size.height - 170 + parallax * 0.6),
        26,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = ink.lime.withValues(alpha: 0.22));
    for (final p in [
      Offset(size.width - 92, 320 - parallax),
      Offset(70, 490 - parallax),
    ]) {
      final d = Path()
        ..moveTo(p.dx, p.dy - 7)
        ..lineTo(p.dx + 7, p.dy)
        ..lineTo(p.dx, p.dy + 7)
        ..lineTo(p.dx - 7, p.dy)
        ..close();
      canvas.drawPath(d, Paint()..color = ink.lime.withValues(alpha: 0.35));
    }
    if (pulsing) {
      // Save ripple: ring expands from bottom-centre (the AI bar).
      final centre = Offset(size.width / 2, size.height - 70);
      canvas.drawCircle(
        centre,
        30 + 320 * pulse,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - pulse) + 0.5
          ..color = ink.lime.withValues(alpha: 0.45 * (1 - pulse)),
      );
      canvas.drawCircle(
        centre,
        14 + 200 * pulse,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * (1 - pulse) + 0.4
          ..color = ink.mint.withValues(alpha: 0.35 * (1 - pulse)),
      );
    }
  }

  @override
  bool shouldRepaint(_GeoPainter old) =>
      old.parallax != parallax ||
      old.pulse != pulse ||
      old.pulsing != pulsing ||
      old.ink != ink;
}

/// One expense: category tile, title + category·wallet·day,
/// amount right-aligned tabular, bookmark mark when pinned.
class ExpenseRow extends StatelessWidget {
  final Expense expense;
  final CategoryDef category;
  final VoidCallback onTap;
  const ExpenseRow({
    super.key,
    required this.expense,
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: category.ink.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(DTRadius.sm),
              ),
              child: AppIcon(category.icon, size: 21, color: category.ink),
            ),
            const SizedBox(width: K.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          expense.note.isEmpty ? category.label : expense.note,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (expense.pinned) ...[
                        const SizedBox(width: DTSpacing.xs),
                        AppIcon(Icons.bookmark, size: 15, color: ink.warning),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${category.label} · ${expense.wallet} · ${dayLabel(expense.date)}',
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: K.s12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (expense.isIncome)
                  Text('+',
                      style: theme.textTheme.headlineSmall?.copyWith(
                          fontSize: DTFontSize.bodyLg, color: ink.success)),
                MoneyText(expense.amount,
                    style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: DTFontSize.bodyLg,
                        color: expense.isIncome ? ink.success : null)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 100% stacked bar — segments morph as category totals change
/// (signature motion: category bar morph).
class StackedBar extends StatelessWidget {
  final List<({Color color, double value})> segments;
  final double height;
  const StackedBar({super.key, required this.segments, this.height = 12});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final total = segments.fold<double>(0, (s, e) => s + e.value);
    if (total <= 0) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: ink.surface2,
          borderRadius: BorderRadius.circular(DTRadius.pill),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(DTRadius.pill),
      child: Row(
        children: [
          for (final seg in segments)
            Expanded(
              flex: math.max(1, (seg.value / total * 1000).round()),
              child: AnimatedContainer(
                duration: DTMotion.chart,
                curve: DTMotion.pageCurve,
                height: height,
                color: seg.color,
              ),
            ),
        ],
      ),
    );
  }
}

/// Thick rounded progress with spring fill.
class ProgressTrack extends StatelessWidget {
  final double value;
  final Color fill;
  final Color track;
  final double height;
  const ProgressTrack({
    super.key,
    required this.value,
    required this.fill,
    required this.track,
    this.height = 12,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, c) => Stack(
        children: [
          Container(
            height: height,
            decoration: BoxDecoration(
              color: track,
              borderRadius: BorderRadius.circular(DTRadius.pill),
            ),
          ),
          AnimatedContainer(
            duration: DTMotion.bar,
            curve: DTMotion.pageCurve,
            height: height,
            width: math.max(height, c.maxWidth * v),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(DTRadius.pill),
            ),
          ),
        ],
      ),
    );
  }
}

/// Donut, top slices only, total in the centre (Insights).
class Donut extends StatelessWidget {
  final List<({Color color, double value})> slices;
  final double size;
  final String centreLabel;
  final double centreValue;
  const Donut({
    super.key,
    required this.slices,
    this.size = 220,
    required this.centreLabel,
    required this.centreValue,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = InkTone.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: DTMotion.donut,
            curve: DTMotion.pageCurve,
            builder: (context, t, _) => CustomPaint(
              size: Size(size, size),
              painter: _DonutPainter(slices, t, ink.surface2),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(centreLabel, style: theme.textTheme.labelMedium),
              const SizedBox(height: 2),
              MoneyText(centreValue,
                  style: theme.textTheme.displaySmall
                      ?.copyWith(fontSize: DTFontSize.displayMd)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<({Color color, double value})> slices;
  final double t;
  final Color empty;
  _DonutPainter(this.slices, this.t, this.empty);

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, e) => s + e.value);
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.butt;
    if (total <= 0) {
      paint.color = empty;
      canvas.drawArc(rect.deflate(14), 0, math.pi * 2, false, paint);
      return;
    }
    var start = -math.pi / 2;
    for (final seg in slices) {
      final sweep = (seg.value / total) * math.pi * 2 * t;
      paint.color = seg.color;
      canvas.drawArc(
          rect.deflate(14), start, math.max(0, sweep - 0.03), false, paint);
      start += (seg.value / total) * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.t != t || old.slices != slices;
}

/// Last-7-days bars, zero baseline, today in coral, staggered grow.
class WeekBars extends StatelessWidget {
  final List<({DateTime day, double total})> days;
  const WeekBars({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final maxV = days.fold<double>(0, (m, d) => math.max(m, d.total));
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < days.length; i++)
          Expanded(
            child: Column(
              children: [
                Text(
                  days[i].total > 0 ? '${days[i].total.round()}' : '',
                  style: theme.textTheme.labelSmall,
                  maxLines: 1,
                  softWrap: false,
                ),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: Duration(
                      milliseconds: DTMotion.chart.inMilliseconds +
                          i * DTMotion.barStaggerMs),
                  curve: DTMotion.pageCurve,
                  width: 22,
                  height: maxV <= 0 ? 6 : 6 + 84 * (days[i].total / maxV),
                  decoration: BoxDecoration(
                    color: i == days.length - 1 ? ink.lime : ink.surface2,
                    borderRadius: BorderRadius.circular(DTRadius.xs),
                    border: i == days.length - 1
                        ? null
                        : Border.all(color: ink.line),
                  ),
                ),
                const SizedBox(height: 6),
                Text(letters[days[i].day.weekday - 1],
                    style: theme.textTheme.labelMedium),
              ],
            ),
          ),
      ],
    );
  }
}

/// Month calendar with the day's total under each date.
class CalendarMonth extends StatelessWidget {
  final DateTime month;
  final Map<int, double> dayTotals;
  final DateTime selected;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDaySelected;
  const CalendarMonth({
    super.key,
    required this.month,
    required this.dayTotals,
    required this.selected,
    required this.onMonthChanged,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final now = DateTime.now();
    final cells = monthGrid(month);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text('${months[month.month - 1]} ${month.year}',
                  style: theme.textTheme.titleLarge),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () =>
                  onMonthChanged(DateTime(month.year, month.month - 1)),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () =>
                  onMonthChanged(DateTime(month.year, month.month + 1)),
            ),
          ],
        ),
        const SizedBox(height: K.s8),
        Row(
          children: [
            for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
              Expanded(
                child:
                    Center(child: Text(d, style: theme.textTheme.labelMedium)),
              ),
          ],
        ),
        const SizedBox(height: K.s8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.78,
          children: [
            for (final cell in cells)
              if (cell == null)
                const SizedBox.shrink()
              else
                _dayCell(context, cell, now),
          ],
        ),
      ],
    );
  }

  Widget _dayCell(BuildContext context, DateTime day, DateTime now) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final total = dayTotals[day.day] ?? 0;
    final isSelected = day.year == selected.year &&
        day.month == selected.month &&
        day.day == selected.day;
    final isToday =
        day.year == now.year && day.month == now.month && day.day == now.day;
    return PressScale(
      onTap: () {
        tapHaptic();
        onDaySelected(day);
      },
      child: AnimatedContainer(
        duration: K.fast,
        curve: K.spring,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isSelected
              ? ink.forest
              : total > 0
                  ? ink.limeSoft
                  : DTColorTokens.transparent,
          borderRadius: BorderRadius.circular(DTRadius.sm),
          border: isToday && !isSelected
              ? Border.all(color: ink.forest, width: 1.4)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: isSelected ? ink.onForest : ink.text,
              ),
            ),
            Text(
              total > 0 ? '${total.round()}' : '',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: DTFontSize.micro,
                color: isSelected ? ink.lime : ink.textMuted,
              ),
              maxLines: 1,
              softWrap: false,
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: K.margin, vertical: K.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: ink.limeSoft,
              borderRadius: BorderRadius.circular(DTRadius.lg),
            ),
            child: AppIcon(icon, size: DTIcon.xl, color: ink.forest),
          ),
          const SizedBox(height: K.s16),
          Text(title, style: theme.textTheme.headlineMedium),
          const SizedBox(height: K.s4),
          Text(body,
              style:
                  theme.textTheme.bodyMedium?.copyWith(color: ink.textMuted)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: K.s16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ink.primary,
                foregroundColor: ink.onPrimary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(DTRadius.pill)),
                padding: const EdgeInsets.symmetric(
                    horizontal: DTSpacing.xl, vertical: 14),
              ),
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Segmented control (wallet, theme, debt direction).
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
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(DTSpacing.xs),
      decoration: BoxDecoration(
        color: ink.surface2,
        borderRadius: BorderRadius.circular(DTRadius.pill),
      ),
      child: Row(
        children: [
          for (final o in options)
            Expanded(
              child: PressScale(
                onTap: () {
                  tapHaptic();
                  onChanged(o.value);
                },
                child: AnimatedContainer(
                  duration: K.fast,
                  curve: K.spring,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: o.value == selected
                        ? ink.forest
                        : DTColorTokens.transparent,
                    borderRadius: BorderRadius.circular(DTRadius.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    o.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: o.value == selected ? ink.onForest : ink.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
