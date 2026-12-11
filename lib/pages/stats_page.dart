// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';
import '../widgets/poster.dart';
import '../widgets/salu_icons.dart';

/// Insights — the dashboard answers, not just charts:
/// where did it go, am I on pace, what repeats.
/// Tap a category to filter the donut; tap a day bar for that day.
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
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding:
                      const EdgeInsets.fromLTRB(K.s24, K.s16, K.s24, K.s24),
                  sliver: SliverList.list(children: [
                    const ArtSectionHeader(
                      art: 'assets/art/insights_banner.svg',
                      eyebrow: 'Insights',
                      title: 'The month,\nat a glance.',
                      subtitle: 'Where it went, how fast, what repeats.',
                    ),
                    const SizedBox(height: K.s24),
                    // Donut as art.
                    Center(
                      child: DonutChart(
                        slices: shownSlices.isEmpty
                            ? [(label: 'None', value: 1, color: ink.surface2)]
                            : shownSlices,
                        center: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'TOTAL',
                              style: theme.textTheme.labelSmall?.copyWith(
                                letterSpacing: 2.5,
                              ),
                            ),
                            AnimatedTaka(
                              value: _selectedCategoryId == null
                                  ? total
                                  : (shownSlices.isEmpty
                                      ? 0
                                      : shownSlices.first.value),
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontSize: 32,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: K.s24),
                    // Category legend — tap to filter.
                    Wrap(
                      spacing: K.s8,
                      runSpacing: K.s8,
                      children: [
                        for (final e in byCat)
                          PressScale(
                            onTap: () => _toggleCategory(e.key),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: _selectedCategoryId == e.key
                                    ? store.categoryById(e.key).ink
                                    : ink.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _selectedCategoryId == e.key
                                      ? Colors.transparent
                                      : ink.line,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _selectedCategoryId == e.key
                                          ? Colors.white
                                          : store.categoryById(e.key).ink,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${store.categoryById(e.key).label} · ${taka(e.value)}',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontSize: 13,
                                      color: _selectedCategoryId == e.key
                                          ? Colors.white
                                          : ink.text,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (byCat.isEmpty) ...[
                      const SizedBox(height: K.s8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(K.r20),
                        child: Container(
                          color: ink.surface,
                          padding: const EdgeInsets.all(K.s24),
                          child: Column(
                            children: [
                              const ArtImage(
                                'assets/art/empty.svg',
                                height: 140,
                              ),
                              const SizedBox(height: K.s12),
                              Text(
                                'No spending yet this month.',
                                style: theme.textTheme.headlineSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: K.s32),
                    Text(
                      'THE WEEK, AS A SKYLINE',
                      style: theme.textTheme.labelMedium?.copyWith(
                        letterSpacing: 2.5,
                        fontSize: 11,
                        color: ink.accent,
                      ),
                    ),
                    const SizedBox(height: K.s16),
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
                    const SizedBox(height: K.s32),
                    Text(
                      'WHAT IT MEANS',
                      style: theme.textTheme.labelMedium?.copyWith(
                        letterSpacing: 2.5,
                        fontSize: 11,
                        color: ink.accent,
                      ),
                    ),
                    const SizedBox(height: K.s16),
                    _InsightRow(
                      icon: SaluIconKind.trendUp,
                      title: 'Daily average',
                      value: taka(store.dailyAverageThisMonth),
                      note: 'per day this month',
                    ),
                    _InsightRow(
                      icon: SaluIconKind.wallet,
                      title: 'Safe to spend',
                      value: safe == null ? '—' : taka(safe),
                      note: safe == null
                          ? 'Set a monthly budget in Settings'
                          : 'per day, for the rest of the month',
                    ),
                    _InsightRow(
                      icon: SaluIconKind.fire,
                      title: 'Biggest single spend',
                      value: biggest == null ? '—' : taka(biggest.amount),
                      note: biggest?.note ?? 'Nothing yet',
                    ),
                    _InsightRow(
                      icon: SaluIconKind.repeat,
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
                    if (recurring.isNotEmpty) ...[
                      const SizedBox(height: K.s8),
                      Text(
                        'REPEATS ITSELF',
                        style: theme.textTheme.labelMedium?.copyWith(
                          letterSpacing: 2.5,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: K.s12),
                      for (final r in recurring.take(3))
                        _InsightRow(
                          icon: SaluIconKind.repeat,
                          title: r.note,
                          value: '×${r.count}',
                          note: 'usually ${taka(r.typical)}',
                        ),
                    ],
                  ]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InsightRow extends StatelessWidget {
  final SaluIconKind icon;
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
      padding: const EdgeInsets.only(bottom: K.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: ink.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: SaluIcon(icon, size: 22, color: ink.primary),
          ),
          const SizedBox(width: K.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(note, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20),
          ),
        ],
      ),
    );
  }
}
