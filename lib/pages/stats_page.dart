// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../models/expense.dart';
import '../services/pdf_report.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';

/// Insights — every chart answers "what changed?": pace verdict,
/// donut (top 4 + Other, centre total), sorted category bars,
/// week bars, recurring, biggest.
class StatsPage extends StatelessWidget {
  final Store store;
  final VoidCallback onAdd;
  const StatsPage({super.key, required this.store, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final now = DateTime.now();
        final byCat = store.monthByCategory;
        final delta = store.lastMonthTotal > 0
            ? (store.monthTotal - store.lastMonthTotal) / store.lastMonthTotal
            : 0.0;
        final pace = store.budgetPaceDelta;
        final top = byCat.take(4).toList();
        final otherTotal = byCat.skip(4).fold<double>(0, (s, e) => s + e.value);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Insights'),
            actions: [
              // PDF report download/share (Salman).
              PressScale(
                key: const ValueKey('insights-pdf-button'),
                onTap: () async {
                  SeenNew.instance.dismiss('insights-pdf');
                  try {
                    final bytes = await buildInsightsPdf(store);
                    await Printing.sharePdf(
                        bytes: bytes, filename: insightsPdfFilename());
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Could not make the PDF — try again')),
                      );
                    }
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: K.margin),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: ink.forest,
                          shape: BoxShape.circle,
                        ),
                        child: AppIcon(Icons.picture_as_pdf_outlined,
                            size: 22, color: ink.lime),
                      ),
                      const SizedBox(width: DTSpacing.sm),
                      NewBadge('insights-pdf'),
                    ],
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 96), // clear floating menu
            children: [
              FadeUp(
                child: Container(
                  margin:
                      const EdgeInsets.fromLTRB(K.margin, K.s8, K.margin, 0),
                  padding: const EdgeInsets.all(K.s24),
                  decoration: ShapeDecoration(
                    color: ink.forest,
                    shape: const AngledBoxShape(radius: 28, slant: 16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: ink.lime,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                            ),
                            child: Text(
                              'THIS MONTH',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: ink.onLime,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (store.lastMonthTotal > 0)
                            Text(
                              delta >= 0
                                  ? '+${(delta * 100).round()}% vs last month'
                                  : '−${(-delta * 100).round()}% vs last month',
                              style: theme.textTheme.labelLarge
                                  ?.copyWith(color: ink.lime),
                            ),
                        ],
                      ),
                      const SizedBox(height: K.s16),
                      AnimatedTaka(
                        value: store.monthSpent,
                        style: theme.textTheme.displayLarge
                            ?.copyWith(color: ink.onForest),
                      ),
                      const SizedBox(height: K.s8),
                      Text(
                        store.monthlyBudget > 0
                            ? pace > 0.02
                                ? 'Spending faster than the month is passing — ${taka(store.monthlyBudget - store.monthTotal)} left.'
                                : pace < -0.02
                                    ? 'Under pace. ${taka(store.monthlyBudget - store.monthTotal)} left, ${taka(store.safeToSpendPerDay ?? 0)}/day safe.'
                                    : 'Right on pace. ${taka(store.monthlyBudget - store.monthTotal)} left.'
                            : 'Daily average ${taka(store.dailyAverageThisMonth)}. Set a budget on Home for pace.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: ink.onForest.withValues(alpha: 0.78),
                        ),
                      ),
                      if (store.monthIncome > 0) ...[
                        const SizedBox(height: K.s12),
                        Row(
                          children: [
                            AppIcon(Icons.arrow_downward,
                                size: DTIcon.sm, color: ink.mint),
                            const SizedBox(width: 6),
                            Text(
                              'Income +${taka(store.monthIncome)} this month',
                              style: theme.textTheme.labelLarge
                                  ?.copyWith(color: ink.mint),
                            ),
                            const SizedBox(width: DTSpacing.sm),
                            NewBadge('stats-income'),
                          ],
                        ),
                      ],
                      const SizedBox(height: K.s20),
                      ProgressTrack(
                        value: budgetPercent(
                            store.monthTotal, store.monthlyBudget),
                        fill: ink.lime,
                        track: ink.onForest.withValues(alpha: 0.18),
                        height: 12,
                      ),
                    ],
                  ),
                ),
              ),
              if (byCat.isEmpty)
                FadeUp(
                  index: 1,
                  child: EmptyState(
                    icon: Icons.bar_chart_outlined,
                    title: 'Nothing to chart yet',
                    body:
                        'Add a few expenses and your month will draw itself here.',
                    actionLabel: 'Add an expense',
                    onAction: onAdd,
                  ),
                )
              else ...[
                FadeUp(
                  index: 1,
                  child: Column(
                    children: [
                      const SectionHeader('Where it went'),
                      Container(
                        margin:
                            const EdgeInsets.symmetric(horizontal: K.margin),
                        padding: const EdgeInsets.all(K.s20),
                        decoration: ShapeDecoration(
                          color: ink.surface,
                          shape: const AngledBoxShape(radius: 24),
                        ),
                        child: Column(
                          children: [
                            Donut(
                              slices: [
                                for (final e in top)
                                  (
                                    color: store.categoryById(e.key).ink,
                                    value: e.value,
                                  ),
                                if (otherTotal > 0)
                                  (color: ink.surface2, value: otherTotal),
                              ],
                              centreLabel: 'Total',
                              centreValue: store.monthTotal,
                            ),
                            const SizedBox(height: K.s20),
                            for (final e in byCat)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color:
                                                store.categoryById(e.key).ink,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: K.s8),
                                        AppIcon(store.categoryById(e.key).icon,
                                            size: 17, color: ink.textMuted),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            store.categoryById(e.key).label,
                                            style: theme.textTheme.titleMedium,
                                          ),
                                        ),
                                        Text(
                                          store.monthTotal > 0
                                              ? '${(e.value / store.monthTotal * 100).round()}%'
                                              : '',
                                          style: theme.textTheme.labelMedium,
                                        ),
                                        const SizedBox(width: K.s12),
                                        MoneyText(e.value,
                                            style: theme.textTheme.headlineSmall
                                                ?.copyWith(
                                                    fontSize:
                                                        DTFontSize.bodyLg)),
                                      ],
                                    ),
                                    const SizedBox(height: 7),
                                    ProgressTrack(
                                      value: byCat.first.value > 0
                                          ? e.value / byCat.first.value
                                          : 0,
                                      fill: store.categoryById(e.key).ink,
                                      track: ink.surface2,
                                      height: 7,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                FadeUp(
                  index: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader('Last 7 days'),
                      Container(
                        margin:
                            const EdgeInsets.symmetric(horizontal: K.margin),
                        padding: const EdgeInsets.all(K.s20),
                        decoration: ShapeDecoration(
                          color: ink.surface,
                          shape: const AngledBoxShape(radius: 24),
                        ),
                        child: WeekBars(days: store.last7Days),
                      ),
                    ],
                  ),
                ),
                FadeUp(
                  index: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader('Answers'),
                      Container(
                        margin:
                            const EdgeInsets.symmetric(horizontal: K.margin),
                        padding: const EdgeInsets.symmetric(
                            horizontal: K.s16, vertical: K.s8),
                        decoration: ShapeDecoration(
                          color: ink.surface,
                          shape: const AngledBoxShape(radius: 24),
                        ),
                        child: Column(
                          children: [
                            _answer(
                              context,
                              Icons.today_outlined,
                              'Today',
                              taka(store.todayTotal),
                            ),
                            _answer(
                              context,
                              Icons.calendar_month_outlined,
                              'Daily average',
                              taka(store.dailyAverageThisMonth),
                            ),
                            if (store.biggestThisMonth != null)
                              _answer(
                                context,
                                Icons.local_fire_department_outlined,
                                'Biggest: ${store.biggestThisMonth!.note}',
                                taka(store.biggestThisMonth!.amount),
                              ),
                            _answer(
                              context,
                              Icons.history_outlined,
                              'Last month',
                              taka(store.lastMonthTotal),
                              last: store.recurring.isEmpty,
                            ),
                            for (var i = 0; i < store.recurring.length; i++)
                              _answer(
                                context,
                                Icons.repeat,
                                '${store.recurring[i].note} ×${store.recurring[i].count}',
                                '${taka(store.recurring[i].typical)} typical',
                                last: i == store.recurring.length - 1,
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.margin, K.s12, K.margin, 0),
                        child: Text(
                          'Month ${now.month}/${now.year} · ${store.expenses.length} expenses total',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _answer(
    BuildContext context,
    IconData icon,
    String label,
    String value, {
    bool last = false,
  }) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: DTSpacing.md),
          child: Row(
            children: [
              AppIcon(icon, size: DTIcon.md, color: ink.textMuted),
              const SizedBox(width: K.s12),
              Expanded(
                child: Text(label,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              Text(value, style: theme.textTheme.titleMedium),
            ],
          ),
        ),
        if (!last) SizedBox(height: DTSpacing.sm),
      ],
    );
  }
}
