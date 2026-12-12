// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';
import 'edit_page.dart';

/// Dedicated Categories page (Salman, 2026-12-12): every category
/// with its month total and share bar, add / edit / delete, tap a
/// category to see its expenses. NEW in v7.1.
class CategoriesPage extends StatelessWidget {
  final Store store;
  const CategoriesPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final monthTotals = {
          for (final e in store.monthByCategory) e.key: e.value
        };
        final maxTotal =
            monthTotals.values.fold<double>(0, (m, v) => v > m ? v : m);
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Text('Categories'),
                const SizedBox(width: DTSpacing.sm),
                const NewBadge(),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: 'New category',
                onPressed: () => editCategorySheet(context, store, null),
              ),
            ],
          ),
          body: Stack(
            children: [
              ListView(
                padding:
                    const EdgeInsets.fromLTRB(K.margin, K.s8, K.margin, K.s32),
                children: [
                  FadeUp(
                    child: Text(
                      'Tap a category to see its expenses. '
                      'Bars show this month.',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: ink.textMuted),
                    ),
                  ),
                  const SizedBox(height: K.s16),
                  for (var i = 0; i < store.categories.length; i++)
                    ScaleIn(
                      index: i,
                      child: _CategoryTile(
                        category: store.categories[i],
                        monthTotal: monthTotals[store.categories[i].id] ?? 0,
                        share: maxTotal <= 0
                            ? 0
                            : (monthTotals[store.categories[i].id] ?? 0) /
                                maxTotal,
                        count:
                            store.categoryUseCounts[store.categories[i].id] ??
                                0,
                        onTap: () => Navigator.of(context).push(
                          KPageRoute(
                            builder: (_) => CategoryDetailPage(
                              store: store,
                              categoryId: store.categories[i].id,
                            ),
                          ),
                        ),
                        onEdit: () => editCategorySheet(
                            context, store, store.categories[i]),
                      ),
                    ),
                  const SizedBox(height: K.s16),
                  FadeUp(
                    index: 4,
                    child: PressScale(
                      onTap: () => editCategorySheet(context, store, null),
                      child: Container(
                        padding:
                            const EdgeInsets.symmetric(vertical: DTSpacing.lg),
                        decoration: BoxDecoration(
                          color: ink.lime,
                          borderRadius: BorderRadius.circular(DTRadius.pill),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(Icons.add,
                                size: DTIcon.md, color: ink.onLime),
                            const SizedBox(width: 6),
                            Text('New category',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(color: ink.onLime)),
                            const SizedBox(width: DTSpacing.sm),
                            const NewBadge(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final CategoryDef category;
  final double monthTotal;
  final double share;
  final int count;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  const _CategoryTile({
    required this.category,
    required this.monthTotal,
    required this.share,
    required this.count,
    required this.onTap,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: K.s12),
        padding: const EdgeInsets.all(K.s16),
        decoration: BoxDecoration(
          color: ink.surface,
          borderRadius: BorderRadius.circular(K.r24),
          border: Border.all(color: ink.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: category.ink.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(DTRadius.md),
                  ),
                  child: AppIcon(category.icon,
                      size: DTIcon.lg, color: category.ink),
                ),
                const SizedBox(width: K.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(category.label,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      Text(
                        count == 1 ? '1 entry' : '$count entries',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                MoneyText(monthTotal,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontSize: DTFontSize.titleSm)),
                IconButton(
                  icon: Icon(Icons.edit_outlined,
                      size: DTIcon.md, color: ink.textMuted),
                  tooltip: 'Edit ${category.label}',
                  onPressed: onEdit,
                ),
              ],
            ),
            const SizedBox(height: K.s12),
            // Category bar morphs as totals change.
            ProgressTrack(
              value: share,
              fill: category.ink,
              track: ink.surface2,
              height: 8,
            ),
          ],
        ),
      ),
    );
  }
}

/// One category's expenses, newest first. Tap to edit an expense.
class CategoryDetailPage extends StatelessWidget {
  final Store store;
  final String categoryId;
  const CategoryDetailPage(
      {super.key, required this.store, required this.categoryId});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final category = store.categoryById(categoryId);
        final items =
            store.expenses.where((e) => e.categoryId == categoryId).toList();
        final monthTotal = store.monthByCategory
            .where((e) => e.key == categoryId)
            .fold<double>(0, (s, e) => s + e.value);
        return Scaffold(
          appBar: AppBar(
            title: Text(category.label),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Edit category',
                onPressed: () => editCategorySheet(context, store, category),
              ),
            ],
          ),
          body: Stack(
            children: [
              ListView(
                padding:
                    const EdgeInsets.fromLTRB(K.margin, K.s8, K.margin, K.s32),
                children: [
                  FadeUp(
                    child: Container(
                      padding: const EdgeInsets.all(K.s20),
                      decoration: BoxDecoration(
                        color: ink.forest,
                        borderRadius: BorderRadius.circular(K.r24),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: category.ink.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(DTRadius.md),
                            ),
                            child: AppIcon(category.icon,
                                size: 26, color: ink.onForest),
                          ),
                          const SizedBox(width: K.s16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('THIS MONTH',
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      color:
                                          ink.onForest.withValues(alpha: 0.7),
                                      letterSpacing: 0.8,
                                    )),
                                AnimatedTaka(
                                  value: monthTotal,
                                  style: theme.textTheme.displaySmall
                                      ?.copyWith(color: ink.onForest),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SectionHeader('Expenses'),
                  if (items.isEmpty)
                    EmptyState(
                      icon: category.icon,
                      title: 'Nothing in ${category.label} yet',
                      body:
                          'Type an expense on Home and file it under ${category.label}.',
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: K.s16, vertical: K.s8),
                      decoration: BoxDecoration(
                        color: ink.surface,
                        borderRadius: BorderRadius.circular(K.r24),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            if (i > 0) Divider(height: 1, color: ink.line),
                            FadeUp(
                              index: i,
                              child: ExpenseRow(
                                expense: items[i],
                                category: category,
                                onTap: () => Navigator.of(context).push(
                                  KPageRoute(
                                    builder: (_) => EditPage(
                                        store: store, existing: items[i]),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Add / edit / delete a category. Form spacing 8/20/24/4.
Future<void> editCategorySheet(
    BuildContext context, Store store, CategoryDef? existing) async {
  final ink = InkTone.of(context);
  final theme = Theme.of(context);
  final label = TextEditingController(text: existing?.label ?? '');
  var iconName = existing?.iconName ?? 'food';
  var inkValue = existing?.inkValue ?? categoryInkPalette.first;
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ink.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(K.r32)),
    ),
    builder: (context) => StatefulBuilder(
      builder: (context, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          K.margin,
          K.s24,
          K.margin,
          MediaQuery.of(context).viewInsets.bottom + K.s24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(existing == null ? 'New category' : 'Edit category',
                    style: theme.textTheme.headlineMedium),
                const SizedBox(width: DTSpacing.sm),
                const NewBadge(),
              ],
            ),
            const SizedBox(height: DTSpacing.xl),
            Text('Name', style: theme.textTheme.labelLarge),
            const SizedBox(height: DTSpacing.sm),
            TextField(
              controller: label,
              autofocus: existing == null,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'e.g. Cigarettes'),
            ),
            const SizedBox(height: DTSpacing.xl),
            Text('Icon', style: theme.textTheme.labelLarge),
            const SizedBox(height: DTSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in categoryIconNames)
                  PressScale(
                    onTap: () => setSheet(() => iconName = name),
                    child: AnimatedContainer(
                      duration: K.fast,
                      curve: K.spring,
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: iconName == name ? ink.forest : ink.surface2,
                        borderRadius: BorderRadius.circular(DTRadius.sm),
                      ),
                      child: AppIcon(
                        iconForCategory(name),
                        size: 22,
                        color: iconName == name ? ink.lime : ink.text,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: DTSpacing.xl),
            Text('Colour', style: theme.textTheme.labelLarge),
            const SizedBox(height: DTSpacing.sm),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final v in categoryInkPalette)
                  PressScale(
                    onTap: () => setSheet(() => inkValue = v),
                    child: AnimatedContainer(
                      duration: K.fast,
                      curve: K.spring,
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Color(v),
                        shape: BoxShape.circle,
                        border: inkValue == v
                            ? Border.all(color: ink.text, width: 3)
                            : null,
                      ),
                      child: inkValue == v
                          ? AppIcon(Icons.check, size: 18, color: ink.onHero)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: DTSpacing.xxl),
            PressScale(
              onTap: () => Navigator.of(context).pop(true),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: DTSpacing.lg),
                decoration: BoxDecoration(
                  color: ink.lime,
                  borderRadius: BorderRadius.circular(DTRadius.pill),
                ),
                alignment: Alignment.center,
                child: Text('Save category',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(color: ink.onLime)),
              ),
            ),
            if (existing != null && existing.id != 'other') ...[
              const SizedBox(height: DTSpacing.md),
              PressScale(
                onTap: () async {
                  await store.deleteCategory(existing.id);
                  if (context.mounted) Navigator.of(context).pop(false);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(
                            '${existing.label} deleted — its expenses moved to Other')));
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: ink.danger),
                    borderRadius: BorderRadius.circular(DTRadius.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text('Delete category',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: ink.danger)),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (saved == true && label.text.trim().isNotEmpty) {
    if (existing != null) {
      await store.saveCategory(existing.copyWith(
        label: label.text.trim(),
        iconName: iconName,
        inkValue: inkValue,
      ));
    } else {
      final id = await store.ensureCategory(label.text.trim(), iconName);
      await store
          .saveCategory(store.categoryById(id).copyWith(inkValue: inkValue));
    }
  }
}
