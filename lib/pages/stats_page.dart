// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';
import 'edit_page.dart';

/// Insights — the dashboard answers, not just charts:
/// where did it go, am I on pace, what repeats.
/// Tap a category (legend or breakdown) to filter the donut.
class StatsPage extends StatefulWidget {
  final Store store;
  const StatsPage({super.key, required this.store});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  String? _selectedCategoryId;
  int? _selectedDay;

  Store get store => widget.store;

  void _toggleCategory(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedCategoryId = _selectedCategoryId == id ? null : id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final byCat = store.monthByCategory;
        final monthTotal = store.monthTotal;
        final lastMonth = store.lastMonthTotal;
        final delta = lastMonth > 0
            ? ((monthTotal - lastMonth) / lastMonth * 100).round()
            : null;
        final biggest = store.biggestThisMonth;
        final recurring = store.recurring;
        final now = DateTime.now();
        const months = [
          'January', 'February', 'March', 'April', 'May', 'June',
          'July', 'August', 'September', 'October', 'November', 'December',
        ];

        // Selection may point at a category that no longer has spend.
        MapEntry<String, double>? selectedEntry;
        for (final e in byCat) {
          if (e.key == _selectedCategoryId) selectedEntry = e;
        }
        final selectedCat = selectedEntry == null
            ? null
            : store.categoryById(selectedEntry.key);
        final maxCatValue =
            byCat.fold<double>(0, (m, e) => e.value > m ? e.value : m);
        final week = store.last7Days;
        final weekTotal = week.fold<double>(0, (s, d) => s + d.total);
        final busiest = week.fold<({DateTime day, double total})?>(
          null,
          (best, d) => best == null || d.total > best.total ? d : best,
        );

        return CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(K.s24, K.s24, K.s24, K.s48),
              sliver: SliverList.list(children: [
                StaggerIn(
                  index: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(months[now.month - 1].toUpperCase(),
                          style: theme.textTheme.labelSmall),
                      const SizedBox(height: K.s4),
                      RevealText(
                        text: 'Insights.',
                        style: theme.textTheme.displayLarge!,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s32),
                if (byCat.isEmpty)
                  StaggerIn(
                    index: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: ink.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.insights_outlined,
                              size: 40, color: ink.primary),
                        ),
                        const SizedBox(height: K.s24),
                        Text('Nothing to show yet.',
                            style: theme.textTheme.headlineMedium),
                        const SizedBox(height: K.s8),
                        Text(
                          'Log a few expenses and this page starts '
                          'answering where the money went — by category, '
                          'by day, and what keeps repeating.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  )
                else ...[
                  // ---- Donut + selectable legend ----
                  StaggerIn(
                    index: 1,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        DonutChart(
                          slices: [
                            for (final e in byCat)
                              (
                                value: e.value,
                                color: selectedEntry == null ||
                                        e.key == selectedEntry.key
                                    ? store.categoryById(e.key).ink
                                    : store
                                        .categoryById(e.key)
                                        .ink
                                        .withValues(alpha: 0.16),
                              ),
                          ],
                          center: AnimatedSwitcher(
                            duration: K.med,
                            transitionBuilder: (child, anim) =>
                                FadeTransition(
                              opacity: anim,
                              child: ScaleTransition(
                                  scale: Tween(begin: 0.94, end: 1.0)
                                      .animate(anim),
                                  child: child),
                            ),
                            child: Column(
                              key: ValueKey(selectedEntry?.key ?? 'all'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  selectedCat == null
                                      ? 'THIS MONTH'
                                      : selectedCat.label.toUpperCase(),
                                  style: theme.textTheme.labelSmall
                                      ?.copyWith(
                                    fontSize: 10,
                                    color: selectedCat?.ink,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                AnimatedTaka(
                                  value:
                                      selectedEntry?.value ?? monthTotal,
                                  format: taka,
                                  style: theme.textTheme.headlineMedium!
                                      .copyWith(fontSize: 24),
                                ),
                                if (selectedEntry != null &&
                                    monthTotal > 0)
                                  Text(
                                    '${(selectedEntry.value / monthTotal * 100).round()}% of month',
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(fontSize: 11),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: K.s16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final e in byCat.take(6))
                                _LegendRow(
                                  cat: store.categoryById(e.key),
                                  percent: monthTotal > 0
                                      ? (e.value / monthTotal * 100).round()
                                      : 0,
                                  selected: e.key == _selectedCategoryId,
                                  dimmed: selectedEntry != null &&
                                      e.key != selectedEntry.key,
                                  onTap: () => _toggleCategory(e.key),
                                ),
                              if (selectedEntry != null)
                                PressScale(
                                  shrink: 0.94,
                                  onTap: () => setState(
                                      () => _selectedCategoryId = null),
                                  child: SizedBox(
                                    height: 48,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.close_rounded,
                                            size: 16, color: ink.primary),
                                        const SizedBox(width: K.s4),
                                        Text('Show all',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: ink.primary,
                                            )),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: K.s32),

                  // ---- Category breakdown bars ----
                  StaggerIn(
                    index: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('WHERE IT WENT',
                            style: theme.textTheme.labelSmall),
                        const SizedBox(height: K.s12),
                        for (final e in byCat)
                          _BreakdownRow(
                            cat: store.categoryById(e.key),
                            amount: e.value,
                            fraction:
                                maxCatValue <= 0 ? 0 : e.value / maxCatValue,
                            percent: monthTotal > 0
                                ? (e.value / monthTotal * 100).round()
                                : 0,
                            selected: e.key == _selectedCategoryId,
                            dimmed: selectedEntry != null &&
                                e.key != selectedEntry.key,
                            onTap: () => _toggleCategory(e.key),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: K.s32),

                  // ---- Week ----
                  StaggerIn(
                    index: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('LAST 7 DAYS',
                                style: theme.textTheme.labelSmall),
                            const Spacer(),
                            AnimatedTaka(
                              value: weekTotal,
                              format: taka,
                              style: theme.textTheme.titleMedium!,
                            ),
                          ],
                        ),
                        const SizedBox(height: K.s16),
                        WeekBars(days: week, format: taka),
                        if (busiest != null && busiest.total > 0) ...[
                          const SizedBox(height: K.s12),
                          Text(
                            'Busiest: ${dayLabel(busiest.day)} · '
                            '${taka(busiest.total)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: K.s32),

                  // ---- Answer cards ----
                  StaggerIn(
                    index: 4,
                    child: Wrap(
                      spacing: K.s12,
                      runSpacing: K.s12,
                      children: [
                        _InsightCard(
                          icon: Icons.calendar_month_outlined,
                          label: 'Daily average',
                          value: taka(store.dailyAverageThisMonth),
                          sub: 'this month so far',
                        ),
                        if (delta != null)
                          _InsightCard(
                            icon: delta <= 0
                                ? Icons.trending_down_rounded
                                : Icons.trending_up_rounded,
                            label: 'Vs last month',
                            value: '${delta > 0 ? '+' : ''}$delta%',
                            sub:
                                '${taka((monthTotal - lastMonth).abs())} '
                                '${delta <= 0 ? 'less' : 'more'} than '
                                '${months[(now.month + 10) % 12]}',
                            color: delta <= 0 ? ink.success : ink.danger,
                          ),
                        if (biggest != null)
                          _InsightCard(
                            icon: Icons.local_fire_department_outlined,
                            label: 'Biggest expense',
                            value: taka(biggest.amount),
                            sub:
                                '${biggest.note} · ${dayLabel(biggest.date)}',
                            color: store.categoryById(biggest.categoryId).ink,
                            onTap: () => Navigator.of(context).push(
                              KPageRoute<void>(
                                builder: (_) => EditPage(
                                  store: store,
                                  existing: biggest,
                                ),
                              ),
                            ),
                          ),
                        if (store.safeToSpendPerDay != null)
                          _InsightCard(
                            icon: Icons.shield_outlined,
                            label: 'Safe to spend',
                            value: taka(store.safeToSpendPerDay!),
                            sub: 'per day, rest of month',
                            color: ink.success,
                          ),
                      ],
                    ),
                  ),

                  // ---- Recurring ----
                  if (recurring.isNotEmpty) ...[
                    const SizedBox(height: K.s32),
                    StaggerIn(
                      index: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('REPEATS OFTEN',
                              style: theme.textTheme.labelSmall),
                          const SizedBox(height: K.s12),
                          for (final r in recurring.take(5))
                            Container(
                              constraints:
                                  const BoxConstraints(minHeight: 52),
                              padding:
                                  const EdgeInsets.symmetric(vertical: K.s8),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom:
                                      BorderSide(color: ink.line, width: 1),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.repeat_rounded,
                                      size: 19, color: ink.textMuted),
                                  const SizedBox(width: K.s12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(r.note,
                                            style:
                                                theme.textTheme.titleMedium,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                        Text(
                                          '${r.count} times · about '
                                          '${taka(r.typical)} each',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  AnimatedTaka(
                                    value: r.typical * r.count,
                                    format: taka,
                                    style: theme.textTheme.titleMedium!,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: K.s32),

                  // ---- Heatmap ----
                  StaggerIn(
                    index: 6,
                    child: _MonthHeatmap(
                      store: store,
                      selectedDay: _selectedDay,
                      onSelectDay: (day) {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedDay =
                            _selectedDay == day ? null : day);
                      },
                    ),
                  ),
                ],
                const SizedBox(height: K.s48),
                StaggerIn(
                  index: 7,
                  child: PressScale(
                    shrink: 0.97,
                    onTap: () async {
                      await Clipboard.setData(
                          ClipboardData(text: store.exportCsv()));
                      if (!context.mounted) return;
                      HapticFeedback.mediumImpact();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('CSV copied — paste it anywhere to save'),
                        ),
                      );
                    },
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: ink.surface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.ios_share_rounded,
                              color: ink.primary, size: 21),
                          const SizedBox(width: K.s8),
                          Text('Export as CSV',
                              style: theme.textTheme.titleMedium),
                        ],
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ],
        );
      },
    );
  }
}

class _LegendRow extends StatelessWidget {
  final CategoryDef cat;
  final int percent;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;
  const _LegendRow({
    required this.cat,
    required this.percent,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      shrink: 0.96,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: K.med,
        opacity: dimmed ? 0.4 : 1,
        child: AnimatedContainer(
          duration: K.fast,
          curve: K.ease,
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: K.s12),
          decoration: BoxDecoration(
            color: selected
                ? Color.alphaBlend(cat.ink.withValues(alpha: 0.12), ink.bg)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(K.r12),
            border: Border.all(
              color: selected ? cat.ink : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: K.fast,
                width: selected ? 13 : 10,
                height: selected ? 13 : 10,
                decoration: BoxDecoration(
                  color: cat.ink,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: K.s8),
              Expanded(
                child: Text(
                  cat.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: ink.text,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$percent%',
                style: theme.textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final CategoryDef cat;
  final double amount;
  final double fraction;
  final int percent;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;
  const _BreakdownRow({
    required this.cat,
    required this.amount,
    required this.fraction,
    required this.percent,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      shrink: 0.985,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: K.med,
        opacity: dimmed ? 0.4 : 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: K.s8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: K.fast,
                    curve: K.ease,
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cat.ink.withValues(alpha: selected ? 0.22 : 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(cat.icon, size: 18, color: cat.ink),
                  ),
                  const SizedBox(width: K.s12),
                  Expanded(
                    child: Text(
                      cat.label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text('$percent%',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(width: K.s12),
                  AnimatedTaka(
                    value: amount,
                    format: taka,
                    style: theme.textTheme.titleMedium!,
                  ),
                ],
              ),
              const SizedBox(height: K.s8),
              Padding(
                padding: const EdgeInsets.only(left: 48),
                child: GrowBar(
                  fraction: fraction,
                  color: cat.ink,
                  height: selected ? 9 : 7,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color? color;
  final VoidCallback? onTap;
  const _InsightCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final width = (MediaQuery.sizeOf(context).width - K.s48 - K.s12) / 2;
    final card = Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 104),
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: color == null
            ? ink.surface
            : Color.alphaBlend(color!.withValues(alpha: 0.07), ink.surface),
        borderRadius: BorderRadius.circular(K.r16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color ?? ink.textMuted),
              const SizedBox(width: K.s8),
              Expanded(
                child: Text(label,
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              if (onTap != null)
                Icon(Icons.arrow_forward_rounded,
                    size: 15, color: ink.textMuted),
            ],
          ),
          const SizedBox(height: K.s8),
          Text(value,
              style: theme.textTheme.headlineMedium!.copyWith(
                fontSize: 24,
                color: color ?? ink.text,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(sub,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
    if (onTap == null) return card;
    return PressScale(shrink: 0.97, onTap: onTap, child: card);
  }
}

/// Month calendar heatmap — darker ink, heavier day. Tap a day
/// to see its total; today is ringed.
class _MonthHeatmap extends StatelessWidget {
  final Store store;
  final int? selectedDay;
  final ValueChanged<int> onSelectDay;
  const _MonthHeatmap({
    required this.store,
    required this.selectedDay,
    required this.onSelectDay,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final firstWeekday = DateTime(now.year, now.month, 1).weekday;
    final totals = [
      for (var d = 1; d <= daysInMonth; d++)
        store.totalOn(DateTime(now.year, now.month, d)),
    ];
    final maxValue = totals.fold<double>(0, (m, v) => v > m ? v : m);
    const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('THIS MONTH, DAY BY DAY',
                style: theme.textTheme.labelSmall),
            const Spacer(),
            Text('less', style: theme.textTheme.bodySmall),
            const SizedBox(width: K.s4),
            for (final a in const [0.18, 0.45, 0.72, 1.0])
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(right: 3),
                decoration: BoxDecoration(
                  color: ink.primary.withValues(alpha: a),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            Text('more', style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: K.s12),
        Row(
          children: [
            for (final letter in weekdayLetters)
              Expanded(
                child: Center(
                  child: Text(letter,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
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
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
          ),
          itemCount: (firstWeekday - 1) + daysInMonth,
          itemBuilder: (context, i) {
            if (i < firstWeekday - 1) return const SizedBox.shrink();
            final day = i - (firstWeekday - 1) + 1;
            final total = totals[day - 1];
            final intensity =
                maxValue <= 0 ? 0.0 : (total / maxValue).clamp(0.0, 1.0);
            final isToday = day == now.day;
            final isSelected = day == selectedDay;
            final isFuture = day > now.day;
            return PressScale(
              shrink: 0.9,
              onTap: isFuture ? null : () => onSelectDay(day),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: intensity.toDouble()),
                duration: Duration(milliseconds: 400 + day * 18),
                curve: K.ease,
                builder: (context, v, child) => AnimatedContainer(
                  duration: K.fast,
                  curve: K.ease,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: total <= 0
                        ? ink.surface
                        : ink.primary.withValues(alpha: 0.18 + 0.82 * v),
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected
                        ? Border.all(color: ink.text, width: 2)
                        : isToday
                            ? Border.all(color: ink.primary, width: 1.6)
                            : null,
                  ),
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isToday || isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isFuture
                          ? ink.textMuted.withValues(alpha: 0.45)
                          : v > 0.55
                              ? ink.onPrimary
                              : ink.textMuted,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        AnimatedSize(
          duration: K.med,
          curve: K.ease,
          alignment: Alignment.topLeft,
          child: selectedDay == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: K.s16),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_outlined,
                          size: 18, color: ink.primary),
                      const SizedBox(width: K.s8),
                      Expanded(
                        child: Text(
                          '${dayLabel(DateTime(now.year, now.month, selectedDay!))} — '
                          '${totals[selectedDay! - 1] > 0 ? taka(totals[selectedDay! - 1]) : 'nothing spent'}',
                          style: theme.textTheme.titleMedium,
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
