// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';
import 'categories_page.dart';

/// Add / edit expense — dedicated page, amount is the hero,
/// CTA spells the amount ("Save ৳450"). Form spacing 8/20/24/4.
class EditPage extends StatefulWidget {
  final Store store;
  final Expense? existing;
  final String? initialNote;
  const EditPage(
      {super.key, required this.store, this.existing, this.initialNote});

  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  late final _amount = TextEditingController(
    text: widget.existing != null ? '${widget.existing!.amount.round()}' : '',
  );
  late final _note = TextEditingController(
    text: widget.existing?.note ?? widget.initialNote ?? '',
  );
  late String _categoryId = widget.existing?.categoryId ?? 'food';
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  late bool _pinned = widget.existing?.pinned ?? false;
  late String _wallet = widget.existing?.wallet ?? 'Cash';
  late bool _isIncome = widget.existing?.isIncome ?? false;

  Store get store => widget.store;
  double get _amountValue =>
      double.tryParse(_amount.text.replaceAll(',', '').trim()) ?? 0;
  bool get _canSave => _amountValue > 0;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      tapHaptic();
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final note = _note.text.trim().isEmpty
        ? store.categoryById(_categoryId).label
        : _note.text.trim();
    HapticFeedback.mediumImpact();
    if (widget.existing != null) {
      await store.updateExpense(widget.existing!.copyWith(
        amount: _amountValue,
        categoryId: _categoryId,
        note: note,
        date: _date,
        pinned: _pinned,
        wallet: _wallet,
        isIncome: _isIncome,
      ));
    } else {
      final now = DateTime.now();
      await store.addExpense(Expense(
        id: 'e${now.microsecondsSinceEpoch}',
        amount: _amountValue,
        categoryId: _categoryId,
        note: note,
        date: _date,
        createdAt: now,
        pinned: _pinned,
        wallet: _wallet,
        isIncome: _isIncome,
      ));
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final e = widget.existing;
    if (e == null) return;
    final ink = InkTone.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this expense?'),
        content: Text('${e.note} · ${taka(e.amount)} · ${dayLabel(e.date)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel', style: TextStyle(color: ink.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ink.danger,
              foregroundColor: ink.onHero,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(DTRadius.pill)),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await store.removeExpense(e.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing
            ? (_isIncome ? 'Edit income' : 'Edit expense')
            : 'Add money'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(K.margin, K.s8, K.margin, K.s32),
          children: [
            FadeUp(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Type', style: theme.textTheme.labelLarge),
                      const SizedBox(width: DTSpacing.sm),
                      const NewBadge(),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.sm),
                  Segmented<bool>(
                    options: const [
                      (value: false, label: 'Expense'),
                      (value: true, label: 'Income'),
                    ],
                    selected: _isIncome,
                    onChanged: (v) => setState(() {
                      _isIncome = v;
                      if (v && _categoryId == 'food') _categoryId = 'salary';
                      if (!v && _categoryId == 'salary') _categoryId = 'food';
                    }),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Amount', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _amount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    autofocus: !editing,
                    onChanged: (_) => setState(() {}),
                    style: theme.textTheme.displayMedium,
                    decoration: InputDecoration(
                      prefixText: '৳ ',
                      prefixStyle: theme.textTheme.headlineLarge
                          ?.copyWith(color: ink.textMuted),
                      hintText: '0',
                    ),
                  ),
                  const SizedBox(height: DTSpacing.xs),
                  Text(
                    store.monthlyBudget > 0
                        ? '${taka(store.monthlyBudget - store.monthTotal)} left of budget'
                        : 'No budget set yet',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: DTSpacing.md),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final v in [20, 50, 100, 500, 1000])
                        PressScale(
                          onTap: () {
                            tapHaptic();
                            setState(() => _amount.text = '$v');
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: DTSpacing.sm),
                            decoration: BoxDecoration(
                              color: ink.limeSoft,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                            ),
                            child:
                                Text('৳$v', style: theme.textTheme.labelLarge),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: DTSpacing.xl),
            FadeUp(
              index: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Title', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _note,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                        hintText: 'e.g. Cha, Rickshaw, Shirt'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DTSpacing.xxl),
            FadeUp(
              index: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Category', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // Create a category right here, select it at once.
                      PressScale(
                        onTap: () async {
                          final before =
                              store.categories.map((c) => c.id).toSet();
                          await editCategorySheet(context, store, null);
                          final created = store.categories
                              .where((c) => !before.contains(c.id))
                              .toList();
                          if (created.isNotEmpty && mounted) {
                            setState(() => _categoryId = created.first.id);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: ink.limeSoft,
                            borderRadius: BorderRadius.circular(DTRadius.pill),
                            border: Border.all(color: ink.lime),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(Icons.add, size: 17, color: ink.text),
                              const SizedBox(width: 5),
                              Text('+ New category',
                                  style: theme.textTheme.labelLarge),
                              const SizedBox(width: 6),
                              const NewBadge(),
                            ],
                          ),
                        ),
                      ),
                      for (final c in store.categories)
                        PressScale(
                          onTap: () {
                            tapHaptic();
                            setState(() => _categoryId = c.id);
                          },
                          child: AnimatedContainer(
                            duration: K.fast,
                            curve: K.spring,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: _categoryId == c.id
                                  ? ink.forest
                                  : ink.surface,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                              border: Border.all(color: ink.line),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppIcon(c.icon,
                                    size: 17,
                                    color:
                                        _categoryId == c.id ? ink.lime : c.ink),
                                const SizedBox(width: 7),
                                Text(
                                  c.label,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: _categoryId == c.id
                                        ? ink.onForest
                                        : ink.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: DTSpacing.xxl),
            FadeUp(
              index: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Wallet', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final w in walletOptions)
                        PressScale(
                          onTap: () {
                            tapHaptic();
                            setState(() => _wallet = w);
                          },
                          child: AnimatedContainer(
                            duration: K.fast,
                            curve: K.spring,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: _wallet == w ? ink.forest : ink.surface,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                              border: Border.all(color: ink.line),
                            ),
                            child: Text(
                              w,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: _wallet == w ? ink.onForest : ink.text,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: DTSpacing.xl),
            FadeUp(
              index: 4,
              child: Column(
                children: [
                  PressScale(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.all(K.s16),
                      decoration: BoxDecoration(
                        color: ink.surface,
                        borderRadius: BorderRadius.circular(K.r16),
                        border: Border.all(color: ink.line),
                      ),
                      child: Row(
                        children: [
                          AppIcon(Icons.calendar_month_outlined,
                              color: ink.textMuted),
                          const SizedBox(width: K.s12),
                          Expanded(
                            child: Text('Date',
                                style: theme.textTheme.titleMedium),
                          ),
                          Text(dayLabel(_date),
                              style: theme.textTheme.titleMedium),
                          const SizedBox(width: DTSpacing.xs),
                          AppIcon(Icons.chevron_right, color: ink.textMuted),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: DTSpacing.md),
                  PressScale(
                    onTap: () {
                      tapHaptic();
                      setState(() => _pinned = !_pinned);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(K.s16),
                      decoration: BoxDecoration(
                        color: ink.surface,
                        borderRadius: BorderRadius.circular(K.r16),
                        border: Border.all(color: ink.line),
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            _pinned ? Icons.bookmark : Icons.bookmark_border,
                            color: _pinned ? ink.warning : ink.textMuted,
                          ),
                          const SizedBox(width: K.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Bookmark',
                                    style: theme.textTheme.titleMedium),
                                Text('Keeps it pinned at the top',
                                    style: theme.textTheme.bodySmall),
                              ],
                            ),
                          ),
                          Switch(
                            value: _pinned,
                            activeThumbColor: ink.onLime,
                            activeTrackColor: ink.lime,
                            onChanged: (v) => setState(() => _pinned = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DTSpacing.xxl),
            FadeUp(
              index: 5,
              child: Column(
                children: [
                  PressScale(
                    onTap: _canSave ? _save : null,
                    child: AnimatedContainer(
                      duration: K.fast,
                      curve: K.spring,
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 17),
                      decoration: BoxDecoration(
                        color: _canSave ? ink.lime : ink.surface2,
                        borderRadius: BorderRadius.circular(DTRadius.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _canSave
                            ? (_isIncome
                                ? 'Save income ${taka(_amountValue)}'
                                : 'Save ${taka(_amountValue)}')
                            : 'Enter an amount',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: _canSave ? ink.onLime : ink.textMuted,
                        ),
                      ),
                    ),
                  ),
                  if (editing) ...[
                    const SizedBox(height: DTSpacing.md),
                    PressScale(
                      onTap: _delete,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        decoration: BoxDecoration(
                          border: Border.all(color: ink.danger),
                          borderRadius: BorderRadius.circular(DTRadius.pill),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                            _isIncome ? 'Delete income' : 'Delete expense',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(color: ink.danger)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
