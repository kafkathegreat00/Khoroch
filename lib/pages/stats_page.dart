// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';

/// Insights — the dashboard answers, not just charts:
/// where did it go, am I on pace, what repeats.
class StatsPage extends StatelessWidget {
  final Store store;
  const StatsPage({super.key, required this.store});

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
                        Icon(Icons.insights_outlined,
                            size: 44, color: ink.textMuted),
                        const SizedBox(height: K.s16),
                        Text('Nothing to show yet',
                            style: theme.textTheme.headlineMedium),
                        const SizedBox(height: K.s8),
                        Text(
                          'Log a few expenses and this page starts '
                          'answering where the money went.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  )
                else ...[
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
                                color: store.categoryById(e.key).ink,
                              ),
                          ],
                          center: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('THIS MONTH',
                                  style: theme.textTheme.labelSmall
                                      ?.copyWith(fontSize: 10)),
                              AnimatedTaka(
                                value: monthTotal,
                                format: taka,
                                style: theme.textTheme.headlineMedium!
                                    .copyWith(fontSize: 24),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: K.s24),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final e in byCat.take(5)) ...[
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
                                    Expanded(
                                      child: Text(
                                        store.categoryById(e.key).label,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: ink.text),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      monthTotal > 0
                                          ? '${(e.value / monthTotal * 100).round()}%'
                                          : '',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: K.s8),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: K.s32),
                  StaggerIn(
                    index: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('LAST 7 DAYS',
                            style: theme.textTheme.labelSmall),
                        const SizedBox(height: K.s16),
                        WeekBars(days: store.last7Days, format: taka),
                      ],
                    ),
                  ),
                  const SizedBox(height: K.s32),
                  StaggerIn(
                    index: 3,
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
                            sub: delta <= 0
                                ? 'spending less — good'
                                : 'spending more',
                            color: delta <= 0 ? ink.success : ink.danger,
                          ),
                        if (biggest != null)
                          _InsightCard(
                            icon: Icons.local_fire_department_outlined,
                            label: 'Biggest expense',
                            value: taka(biggest.amount),
                            sub: biggest.note,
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
                  if (recurring.isNotEmpty) ...[
                    const SizedBox(height: K.s32),
                    StaggerIn(
                      index: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('REPEATS OFTEN',
                              style: theme.textTheme.labelSmall),
                          const SizedBox(height: K.s12),
                          for (final r in recurring.take(4))
                            Padding(
                              padding: const EdgeInsets.only(bottom: K.s12),
                              child: Row(
                                children: [
                                  Icon(Icons.repeat_rounded,
                                      size: 19, color: ink.textMuted),
                                  const SizedBox(width: K.s12),
                                  Expanded(
                                    child: Text(r.note,
                                        style: theme.textTheme.titleMedium),
                                  ),
                                  Text('${r.count}× · ~${taka(r.typical)}',
                                      style: theme.textTheme.bodySmall),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: K.s32),
                  StaggerIn(
                    index: 5,
                    child: _MonthHeatmap(store: store),
                  ),
                ],
                const SizedBox(height: K.s48),
                StaggerIn(
                  index: 6,
                  child: _CategoriesSection(store: store),
                ),
                const SizedBox(height: K.s32),
                StaggerIn(
                  index: 7,
                  child: PressScale(
                    onTap: () async {
                      await Clipboard.setData(
                          ClipboardData(text: store.exportCsv()));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'CSV copied — paste it anywhere to save'),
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

class _InsightCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color? color;
  const _InsightCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final width = (MediaQuery.sizeOf(context).width - K.s48 - K.s12) / 2;
    return Container(
      width: width,
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(K.r16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
            ],
          ),
          const SizedBox(height: K.s8),
          Text(value,
              style: theme.textTheme.headlineMedium!.copyWith(
                fontSize: 24,
                color: color ?? ink.text,
              )),
          const SizedBox(height: 2),
          Text(sub,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

/// Month calendar heatmap — darker ink, heavier day.
class _MonthHeatmap extends StatelessWidget {
  final Store store;
  const _MonthHeatmap({required this.store});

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('THIS MONTH, DAY BY DAY', style: theme.textTheme.labelSmall),
        const SizedBox(height: K.s12),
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
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: intensity.toDouble()),
              duration: Duration(milliseconds: 400 + day * 18),
              curve: K.ease,
              builder: (context, v, child) => Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: total <= 0
                      ? ink.surface
                      : ink.primary.withValues(alpha: 0.18 + 0.82 * v),
                  borderRadius: BorderRadius.circular(10),
                  border: isToday
                      ? Border.all(color: ink.primary, width: 1.6)
                      : null,
                ),
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                    color: v > 0.55 ? ink.onPrimary : ink.textMuted,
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

/// Category management — rename, recolour, delete your own.
class _CategoriesSection extends StatefulWidget {
  final Store store;
  const _CategoriesSection({required this.store});

  @override
  State<_CategoriesSection> createState() => _CategoriesSectionState();
}

class _CategoriesSectionState extends State<_CategoriesSection> {
  final TextEditingController _newName = TextEditingController();
  bool _adding = false;

  @override
  void dispose() {
    _newName.dispose();
    super.dispose();
  }

  Future<void> _editCategory(CategoryDef cat) async {
    final controller = TextEditingController(text: cat.label);
    var inkValue = cat.inkValue;
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ink.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(K.r28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                K.s24,
                K.s24,
                K.s24,
                MediaQuery.viewInsetsOf(sheetContext).bottom + K.s24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Edit category',
                      style: theme.textTheme.headlineMedium),
                  const SizedBox(height: K.s16),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 17),
                    decoration: const InputDecoration(hintText: 'Name'),
                  ),
                  const SizedBox(height: K.s24),
                  Wrap(
                    spacing: K.s12,
                    runSpacing: K.s12,
                    children: [
                      for (final value in categoryInkPalette)
                        PressScale(
                          shrink: 0.88,
                          onTap: () =>
                              setSheetState(() => inkValue = value),
                          child: AnimatedContainer(
                            duration: K.fast,
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Color(value),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: inkValue == value
                                    ? ink.text
                                    : Colors.transparent,
                                width: 2.4,
                              ),
                            ),
                            child: inkValue == value
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 20)
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: K.s24),
                  Row(
                    children: [
                      if (!cat.builtin)
                        PressScale(
                          onTap: () async {
                            await widget.store.deleteCategory(cat.id);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop(false);
                            }
                          },
                          child: Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(
                                horizontal: K.s24),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('Delete',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(color: ink.danger)),
                          ),
                        ),
                      const Spacer(),
                      PressScale(
                        onTap: () => Navigator.of(sheetContext).pop(true),
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(
                              horizontal: K.s32),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: ink.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text('Save',
                              style: TextStyle(
                                color: ink.onPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              )),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (saved == true && controller.text.trim().isNotEmpty) {
      await widget.store.saveCategory(cat.copyWith(
        label: controller.text.trim(),
        inkValue: inkValue,
      ));
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('CATEGORIES', style: theme.textTheme.labelSmall),
            const Spacer(),
            PressScale(
              onTap: () => setState(() => _adding = !_adding),
              child: Row(
                children: [
                  Icon(Icons.add_rounded, size: 18, color: ink.primary),
                  const SizedBox(width: 2),
                  Text('Add',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: ink.primary,
                        fontWeight: FontWeight.w700,
                      )),
                ],
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: K.med,
          curve: K.ease,
          child: _adding
              ? Padding(
                  padding: const EdgeInsets.only(top: K.s12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newName,
                          autofocus: true,
                          style: theme.textTheme.bodyMedium,
                          decoration: const InputDecoration(
                            hintText: 'New category name',
                          ),
                          onSubmitted: (_) async {
                            await widget.store
                                .ensureCategory(_newName.text, 'receipt');
                            _newName.clear();
                            if (mounted) setState(() => _adding = false);
                          },
                        ),
                      ),
                      PressScale(
                        onTap: () async {
                          await widget.store
                              .ensureCategory(_newName.text, 'receipt');
                          _newName.clear();
                          if (mounted) setState(() => _adding = false);
                        },
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(Icons.check_circle_rounded,
                              color: ink.primary),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: K.s12),
        Wrap(
          spacing: K.s8,
          runSpacing: K.s8,
          children: [
            for (final c in widget.store.categories)
              PressScale(
                shrink: 0.93,
                onTap: () => _editCategory(c),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: K.s16, vertical: K.s12),
                  decoration: BoxDecoration(
                    color: ink.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(c.icon, size: 18, color: c.ink),
                      const SizedBox(width: K.s8),
                      Text(c.label,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: K.s8),
        Text('Tap a category to rename or recolour it.',
            style: theme.textTheme.bodySmall),
      ],
    );
  }
}
