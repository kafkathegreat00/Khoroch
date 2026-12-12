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

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(K.margin, K.s24, K.margin, K.s12),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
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
                borderRadius: BorderRadius.circular(14),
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
                        const SizedBox(width: 4),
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
            MoneyText(expense.amount,
                style: theme.textTheme.headlineSmall?.copyWith(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

/// 100% stacked bar — the home-screen donut replacement.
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
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Row(
        children: [
          for (final seg in segments)
            Expanded(
              flex: math.max(1, (seg.value / total * 1000).round()),
              child: AnimatedContainer(
                duration: K.med,
                curve: K.spring,
                height: height,
                color: seg.color,
              ),
            ),
        ],
      ),
    );
  }
}

/// Thick rounded progress with a stop dot (M3 progress language).
class ProgressTrack extends StatelessWidget {
  final double value; // 0..1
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
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          AnimatedContainer(
            duration: K.slow,
            curve: K.spring,
            height: height,
            width: math.max(height, c.maxWidth * v),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(999),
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
            duration: const Duration(milliseconds: 700),
            curve: K.ease,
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
                  style: theme.textTheme.displaySmall?.copyWith(fontSize: 30)),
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

/// Last-7-days bars, zero baseline, today in lime.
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
                ),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: K.slow,
                  curve: K.spring,
                  width: 22,
                  height: maxV <= 0 ? 6 : 6 + 84 * (days[i].total / maxV),
                  decoration: BoxDecoration(
                    color: i == days.length - 1 ? ink.lime : ink.surface2,
                    borderRadius: BorderRadius.circular(8),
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

/// Month calendar with the day's total under each date
/// (Money Manager local model). Tap a day to inspect it.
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
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isSelected
              ? ink.forest
              : total > 0
                  ? ink.limeSoft
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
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
                fontSize: 9,
                color: isSelected ? ink.lime : ink.textMuted,
              ),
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
              borderRadius: BorderRadius.circular(20),
            ),
            child: AppIcon(icon, size: 28, color: ink.forest),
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
                    borderRadius: BorderRadius.circular(999)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ink.surface2,
        borderRadius: BorderRadius.circular(999),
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
                    color:
                        o.value == selected ? ink.forest : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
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
