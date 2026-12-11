// ignore_for_file: type=lint, deprecated_member_use
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../theme/tokens.dart';
import 'motion.dart';

/// Spendrova visual language, adapted — not copied — from Roohi
/// Mobile's Spendrova shot: vivid lime #CEF62E, white, charcoal
/// #201F1F, mint #30E48D. Large bold amounts, small grey labels,
/// thick bars with a hatched track, lime-highlighted calendar
/// dates, a segmented progress bar, a black pill with a mint "+".
/// No blue anywhere.

/// Share of a budget spent, clamped to 0..1. No budget means 0.
double budgetPercent(double spent, double budget) =>
    budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0).toDouble();

/// Days in a month.
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// A month as a Mon-first grid: leading nulls for the days before
/// the 1st, then one DateTime per day of the month.
List<DateTime?> monthGrid(DateTime month) {
  final first = DateTime(month.year, month.month, 1);
  final blanks = first.weekday - 1; // Mon = 1
  final days = daysInMonth(month.year, month.month);
  return [
    for (var i = 0; i < blanks; i++) null,
    for (var d = 1; d <= days; d++) DateTime(month.year, month.month, d),
  ];
}

/// Thick progress bar with a hatched track — the Spendrova hero
/// bar. The track is a pale fill with diagonal hatch lines; the
/// fill is a solid colour that grows on the spring.
class HatchedProgressBar extends StatelessWidget {
  final double value; // 0..1, clamped
  final Color fill;
  final Color track;
  final double height;
  const HatchedProgressBar({
    super.key,
    required this.value,
    required this.fill,
    required this.track,
    this.height = 14,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0).toDouble();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              // Hatched track.
              CustomPaint(
                size: Size(width, height),
                painter: _HatchPainter(
                  color: track,
                  radius: height / 2,
                ),
              ),
              // Solid fill, growing on the spring.
              AnimatedContainer(
                duration: K.med,
                curve: K.spring,
                width: math.max(height, width * v),
                height: height,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HatchPainter extends CustomPainter {
  final Color color;
  final double radius;
  const _HatchPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = color.withValues(alpha: 0.35);
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(rrect, bg);
    canvas.save();
    canvas.clipRRect(rrect);
    final hatch = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    // Diagonal hatch lines, bottom-left to top-right.
    for (var x = -size.height; x < size.width + size.height; x += 10) {
      canvas.drawLine(
        Offset(x.toDouble(), size.height),
        Offset(x + size.height, 0),
        hatch,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HatchPainter old) =>
      old.color != color || old.radius != radius;
}

/// Segmented progress bar — one segment per category, widths by
/// share, 2px gaps, rounded ends. The Spendrova balance bar.
class SegmentedProgressBar extends StatelessWidget {
  final List<double> values;
  final List<Color> colors;
  final double height;
  const SegmentedProgressBar({
    super.key,
    required this.values,
    required this.colors,
    this.height = 12,
  });

  @override
  Widget build(BuildContext context) {
    final total = values.fold<double>(0, (s, v) => s + v);
    final ink = InkTone.of(context);
    if (total <= 0) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: ink.surface2,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final gap = 2.0 * (values.length - 1);
        return Row(
          children: [
            for (var i = 0; i < values.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              AnimatedContainer(
                duration: K.med,
                curve: K.spring,
                width: math.max(
                  4,
                  (width - gap) * (values[i] / total),
                ),
                height: height,
                decoration: BoxDecoration(
                  color: colors[i % colors.length],
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// A small lime pill — the Spendrova "+16%" chip. Dark text on
/// lime, never white on lime.
class LimePill extends StatelessWidget {
  final String label;
  const LimePill(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ink.lime,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: ink.onLime,
          fontSize: 13,
        ),
      ),
    );
  }
}

/// One category progress row — "Food · ৳424 of ৳920 spent" with
/// a thick lime bar underneath. The target is the monthly budget
/// when one is set, otherwise the month total.
class CategoryProgressRow extends StatelessWidget {
  final String label;
  final Color dot;
  final double spent;
  final double target;
  final String targetLabel;
  const CategoryProgressRow({
    super.key,
    required this.label,
    required this.dot,
    required this.spent,
    required this.target,
    required this.targetLabel,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final value = target > 0 ? (spent / target).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: K.s8),
              Expanded(
                child: Text(label, style: theme.textTheme.bodyMedium),
              ),
              Text(
                '${taka(spent)} of ${taka(target)} $targetLabel',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: K.s8),
          HatchedProgressBar(
            value: value,
            fill: ink.lime,
            track: ink.surface2,
            height: 10,
          ),
        ],
      ),
    );
  }
}

/// Month calendar — Mon first, lime-highlighted dates that have
/// expenses, today outlined, the selected day in charcoal.
/// Tapping a day selects it; chevrons move the month.
class CalendarMonth extends StatelessWidget {
  final DateTime month;
  final Map<int, double> dayTotals; // day of month -> spent
  final DateTime? selected;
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

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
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

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final grid = monthGrid(month);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_months[month.month - 1]} ${month.year}',
                style: theme.textTheme.headlineSmall,
              ),
            ),
            PressScale(
              onTap: () => onMonthChanged(
                DateTime(month.year, month.month - 1),
              ),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ink.line),
                ),
                child: Icon(CupertinoIcons.chevron_left,
                    size: 16, color: ink.text),
              ),
            ),
            const SizedBox(width: K.s8),
            PressScale(
              onTap: () => onMonthChanged(
                DateTime(month.year, month.month + 1),
              ),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ink.line),
                ),
                child: Icon(CupertinoIcons.chevron_right,
                    size: 16, color: ink.text),
              ),
            ),
          ],
        ),
        const SizedBox(height: K.s16),
        Row(
          children: [
            for (final w in _weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    w,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: ink.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: K.s8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: 1,
          ),
          itemCount: grid.length,
          itemBuilder: (context, i) {
            final day = grid[i];
            if (day == null) return const SizedBox.shrink();
            final isSelected = selected != null &&
                day.year == selected!.year &&
                day.month == selected!.month &&
                day.day == selected!.day;
            final isToday = day == today;
            final hasSpent = (dayTotals[day.day] ?? 0) > 0;
            final Color bg;
            final Color fg;
            final Border? border;
            if (isSelected) {
              bg = ink.primary;
              fg = ink.onPrimary;
              border = null;
            } else if (hasSpent) {
              bg = ink.lime;
              fg = ink.onLime;
              border = null;
            } else if (isToday) {
              bg = Colors.transparent;
              fg = ink.text;
              border = Border.all(color: ink.lime, width: 2);
            } else {
              bg = Colors.transparent;
              fg = ink.text;
              border = null;
            }
            return PressScale(
              onTap: () => onDaySelected(day),
              child: Container(
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  border: border,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${day.day}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: fg,
                    fontWeight: isSelected || hasSpent ? FontWeight.w700 : null,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
