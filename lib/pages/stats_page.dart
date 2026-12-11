// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/motion.dart';

/// Insights — standard iOS cards. Donut in a card, legend as
/// standard rows (tap one to filter, tap again to clear), week
/// bars in a card, and the answers as standard rows. No art
/// banners, no skyline metaphors, no poster titles.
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
        final total = store.monthTotal;
        final slices = [
          for (final e in byCat)
            (
              label: store.categoryById(e.key).label,
              value: e.value,
              color: store.categoryById(e.key).ink,
            ),
        ];
        final shownSlices = _selectedCategoryId == null
            ? slices
            : slices.where((s) {
                final id = store.categories
                    .firstWhere(
                      (c) => c.label == s.label,
                      orElse: () => store.categories.last,
                    )
                    .id;
                return id == _selectedCategoryId;
              }).toList();
        final days = store.last7Days;
        final selectedDayTotal =
            _selectedDay == null ? null : days[_selectedDay!].total;
        final safe = store.safeToSpendPerDay;
        final pace = store.budgetPaceDelta;
        final biggest = store.biggestThisMonth;
        final recurring = store.recurring;

        return Scaffold(
          appBar: AppBar(title: const Text('Insights')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: K.s24),
            children: [
              // ---- Spending by category ----
              const SectionLabel('Spending by category'),
              if (byCat.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: K.s16),
                  child: Container(
                    padding: const EdgeInsets.all(K.s24),
                    decoration: BoxDecoration(
                      color: ink.surface,
                      borderRadius: BorderRadius.circular(K.r16),
                    ),
                    child: Column(
                      children: [
                        AppIcon(CupertinoIcons.chart_pie,
                            size: 36, color: ink.textMuted),
                        const SizedBox(height: K.s16),
                        Text('No spending yet this month',
                            style: theme.textTheme.headlineSmall),
                        const SizedBox(height: K.s8),
                        Text(
                          'Add an expense from Home to see it here.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: ink.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                SpringFadeIn(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: K.s16),
                    padding: const EdgeInsets.all(K.s16),
                    decoration: BoxDecoration(
                      color: ink.surface,
                      borderRadius: BorderRadius.circular(K.r16),
                    ),
                    child: Center(
                      child: DonutChart(
                        slices: shownSlices.isEmpty
                            ? [(label: 'None', value: 1, color: ink.surface2)]
                            : shownSlices,
                        center: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'TOTAL',
                              style: theme.textTheme.labelSmall,
                            ),
                            AnimatedTaka(
                              value: _selectedCategoryId == null
                                  ? total
                                  : (shownSlices.isEmpty
                                      ? 0
                                      : shownSlices.first.value),
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontSize: 28,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: K.s12),
                SpringFadeIn(
                  delay: const Duration(milliseconds: 70),
                  child: GroupCard(
                    children: [
                      for (final e in byCat)
                        PressScale(
                          onTap: () => _toggleCategory(e.key),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: K.s16, vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: store.categoryById(e.key).ink,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: K.s12),
                                Expanded(
                                  child: Text(
                                    store.categoryById(e.key).label,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                                Text(
                                  taka(e.value),
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(fontSize: 17),
                                ),
                                if (_selectedCategoryId == e.key) ...[
                                  const SizedBox(width: K.s8),
                                  AppIcon(CupertinoIcons.checkmark,
                                      size: 16, color: ink.primary),
                                ],
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: K.s16, top: K.s8),
                  child: Text(
                    'Tap a category to filter the chart. Tap it again to clear.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
              // ---- This week ----
              const SectionLabel('This week'),
              SpringFadeIn(
                delay: const Duration(milliseconds: 140),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: K.s16),
                  padding: const EdgeInsets.all(K.s16),
                  decoration: BoxDecoration(
                    color: ink.surface,
                    borderRadius: BorderRadius.circular(K.r16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WeekBars(
                        days: days,
                        selected: _selectedDay,
                        onSelect: (i) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedDay = _selectedDay == i ? null : i;
                          });
                        },
                      ),
                      if (selectedDayTotal != null) ...[
                        const SizedBox(height: K.s12),
                        Text(
                          '${dayLabel(days[_selectedDay!].day)} · ${taka(selectedDayTotal)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: ink.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // ---- What it means ----
              const SectionLabel('What it means'),
              SpringFadeIn(
                delay: const Duration(milliseconds: 210),
                child: GroupCard(
                  children: [
                    _InsightRow(
                      icon: CupertinoIcons.chart_bar,
                      title: 'Daily average',
                      value: taka(store.dailyAverageThisMonth),
                      note: 'per day this month',
                    ),
                    _InsightRow(
                      icon: CupertinoIcons.creditcard,
                      title: 'Safe to spend',
                      value: safe == null ? '—' : taka(safe),
                      note: safe == null
                          ? 'Set a monthly budget in Settings'
                          : 'per day, for the rest of the month',
                    ),
                    _InsightRow(
                      icon: CupertinoIcons.flame,
                      title: 'Biggest single spend',
                      value: biggest == null ? '—' : taka(biggest.amount),
                      note: biggest?.note ?? 'Nothing yet',
                    ),
                    _InsightRow(
                      icon: CupertinoIcons.repeat,
                      title: 'Pace',
                      value: store.monthlyBudget <= 0
                          ? '—'
                          : (pace > 0.02
                              ? 'Faster than the month'
                              : pace < -0.02
                                  ? 'Slower than the month'
                                  : 'Right on pace'),
                      note: store.monthlyBudget <= 0
                          ? 'Set a budget to see your pace'
                          : '${(pace * 100).abs().round()}% ${pace >= 0 ? 'ahead' : 'behind'}',
                    ),
                    for (final r in recurring.take(3))
                      _InsightRow(
                        icon: CupertinoIcons.repeat,
                        title: r.note,
                        value: '×${r.count}',
                        note: 'usually ${taka(r.typical)}',
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InsightRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String note;
  const _InsightRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: K.s16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(icon, size: 22, color: ink.textMuted),
          const SizedBox(width: K.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 2),
                Text(note, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(fontSize: 17),
          ),
        ],
      ),
    );
  }
}
