// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import '../services/l10n.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';
import 'edit_page.dart';

/// One calendar date's history (v10.3.1, Salman): tapping a
/// date on Home opens THIS page — the day's entries no longer
/// sit at the bottom of the homepage.
class DayHistoryPage extends StatelessWidget {
  final Store store;
  final DateTime date;
  const DayHistoryPage({super.key, required this.store, required this.date});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final entries = store.expenses
            .where((e) =>
                e.date.year == date.year &&
                e.date.month == date.month &&
                e.date.day == date.day)
            .toList();
        return Scaffold(
          appBar: AppBar(title: Text('History'.tr)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(K.margin, K.s8, K.margin, 96),
            children: [
              FadeUp(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dayLabel(date),
                        style: theme.textTheme.headlineMedium),
                    const SizedBox(height: DTSpacing.sm),
                    MoneyText(store.totalOn(date),
                        style: theme.textTheme.displaySmall),
                    const SizedBox(height: DTSpacing.xs),
                    Text(
                      entries.isEmpty
                          ? 'No entries on this day.'.tr
                          : '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'}',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: ink.textMuted),
                    ),
                  ],
                ),
              ),
              if (entries.isNotEmpty) ...[
                const SizedBox(height: DTSpacing.xxl),
                FadeUp(
                  index: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: K.s16, vertical: K.s8),
                    decoration: BoxDecoration(
                      color: ink.surface,
                      borderRadius: BorderRadius.circular(DTRadius.xl),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < entries.length; i++) ...[
                          if (i > 0) const SizedBox(height: DTSpacing.sm),
                          ExpenseRow(
                            expense: entries[i],
                            category: store.categoryById(entries[i].categoryId),
                            onTap: () => Navigator.of(context).push(
                              KPageRoute(
                                builder: (_) => EditPage(
                                    store: store, existing: entries[i]),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
