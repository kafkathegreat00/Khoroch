// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';

/// Add / edit expense — dedicated full page, English UI.
class EditPage extends StatefulWidget {
  final Store store;
  final Expense? existing;
  final double? initialAmount;
  final String? initialNote;
  final String? initialCategoryId;

  const EditPage({
    super.key,
    required this.store,
    this.existing,
    this.initialAmount,
    this.initialNote,
    this.initialCategoryId,
  });

  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  final TextEditingController _newCategory = TextEditingController();
  late String _categoryId;
  late DateTime _date;
  late bool _pinned;
  bool _addingCategory = false;
  bool _shake = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amount = TextEditingController(
      text: (e?.amount ?? widget.initialAmount)?.round().toString() ?? '',
    );
    _note = TextEditingController(text: e?.note ?? widget.initialNote ?? '');
    _categoryId = e?.categoryId ?? widget.initialCategoryId ?? 'other';
    _date = e?.date ?? DateTime.now();
    _pinned = e?.pinned ?? false;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _newCategory.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) {
      HapticFeedback.heavyImpact();
      setState(() => _shake = true);
      Future.delayed(const Duration(milliseconds: 420), () {
        if (mounted) setState(() => _shake = false);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an amount first')),
      );
      return;
    }
    final now = DateTime.now();
    final expense = Expense(
      id: widget.existing?.id ?? 'e${now.microsecondsSinceEpoch}',
      amount: amount,
      categoryId: _categoryId,
      note: _note.text.trim().isEmpty
          ? widget.store.categoryById(_categoryId).label
          : _note.text.trim(),
      date: DateTime(_date.year, _date.month, _date.day),
      createdAt: widget.existing?.createdAt ?? now,
      pinned: _pinned,
    );
    if (widget.existing == null) {
      await widget.store.addExpense(expense);
    } else {
      await widget.store.updateExpense(expense);
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _createCategory() async {
    final label = _newCategory.text.trim();
    if (label.isEmpty) return;
    final id = await widget.store.ensureCategory(label, 'receipt');
    if (!mounted) return;
    setState(() {
      _categoryId = id;
      _addingCategory = false;
      _newCategory.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final cat = widget.store.categoryById(_categoryId);
    final isNew = widget.existing == null;
    return Scaffold(
      body: AnimatedContainer(
        duration: K.med,
        curve: K.ease,
        color: Color.alphaBlend(cat.ink.withValues(alpha: 0.07), ink.bg),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(K.s8, K.s8, K.s16, 0),
                child: Row(
                  children: [
                    PressScale(
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(Icons.arrow_back_rounded),
                      ),
                    ),
                    Text(
                      isNew ? 'New expense' : 'Edit expense',
                      style: theme.textTheme.titleMedium,
                    ),
                    const Spacer(),
                    PressScale(
                      onTap: () => setState(() => _pinned = !_pinned),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: AnimatedSwitcher(
                          duration: K.fast,
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(scale: anim, child: child),
                          child: Icon(
                            _pinned
                                ? Icons.push_pin_rounded
                                : Icons.push_pin_outlined,
                            key: ValueKey(_pinned),
                            color: _pinned ? cat.ink : ink.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding:
                      const EdgeInsets.fromLTRB(K.s24, K.s24, K.s24, K.s24),
                  children: [
                    StaggerIn(
                      index: 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AMOUNT', style: theme.textTheme.labelSmall),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: _shake ? 1 : 0),
                            duration: const Duration(milliseconds: 400),
                            builder: (context, t, child) {
                              final dx = _shake
                                  ? 8 * (1 - t) * (t * 24 % 2 < 1 ? 1 : -1)
                                  : 0.0;
                              return Transform.translate(
                                offset: Offset(dx, 0),
                                child: child,
                              );
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                AnimatedDefaultTextStyle(
                                  duration: K.med,
                                  style: theme.textTheme.headlineMedium!
                                      .copyWith(color: cat.ink),
                                  child: const Text('৳'),
                                ),
                                const SizedBox(width: K.s8),
                                Expanded(
                                  child: TextField(
                                    controller: _amount,
                                    autofocus: isNew,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    style: theme.textTheme.displayLarge
                                        ?.copyWith(fontSize: 52),
                                    decoration: const InputDecoration(
                                      hintText: '0',
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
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
                    StaggerIn(
                      index: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('WHAT FOR?',
                              style: theme.textTheme.labelSmall),
                          TextField(
                            controller: _note,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(fontSize: 17),
                            decoration: const InputDecoration(
                              hintText: 'Rickshaw, tea, groceries…',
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
                          Text('CATEGORY',
                              style: theme.textTheme.labelSmall),
                          const SizedBox(height: K.s12),
                          Wrap(
                            spacing: K.s8,
                            runSpacing: K.s8,
                            children: [
                              for (final c in widget.store.categories)
                                PressScale(
                                  shrink: 0.93,
                                  onTap: () =>
                                      setState(() => _categoryId = c.id),
                                  child: AnimatedContainer(
                                    duration: K.fast,
                                    curve: K.ease,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: K.s16, vertical: K.s12),
                                    decoration: BoxDecoration(
                                      color: _categoryId == c.id
                                          ? c.ink
                                          : ink.surface,
                                      borderRadius:
                                          BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(c.icon,
                                            size: 18,
                                            color: _categoryId == c.id
                                                ? Colors.white
                                                : c.ink),
                                        const SizedBox(width: K.s8),
                                        Text(
                                          c.label,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: _categoryId == c.id
                                                ? Colors.white
                                                : ink.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              PressScale(
                                shrink: 0.93,
                                onTap: () => setState(
                                    () => _addingCategory = !_addingCategory),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: K.s16, vertical: K.s12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                        color: ink.surface2, width: 1.4),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.add_rounded,
                                          size: 18, color: ink.textMuted),
                                      const SizedBox(width: K.s4),
                                      Text('New',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: ink.textMuted)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AnimatedSize(
                            duration: K.med,
                            curve: K.ease,
                            child: _addingCategory
                                ? Padding(
                                    padding: const EdgeInsets.only(top: K.s16),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _newCategory,
                                            autofocus: true,
                                            style: theme.textTheme.bodyMedium,
                                            decoration: const InputDecoration(
                                              hintText:
                                                  'Category name, e.g. Cigarettes',
                                            ),
                                            onSubmitted: (_) =>
                                                _createCategory(),
                                          ),
                                        ),
                                        PressScale(
                                          onTap: _createCategory,
                                          child: SizedBox(
                                            width: 48,
                                            height: 48,
                                            child: Icon(
                                                Icons.check_circle_rounded,
                                                color: ink.primary),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: K.s32),
                    StaggerIn(
                      index: 3,
                      child: PressScale(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime(2020),
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setState(() => _date = picked);
                          }
                        },
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_outlined,
                                size: 20, color: ink.textMuted),
                            const SizedBox(width: K.s12),
                            AnimatedSwitcher(
                              duration: K.fast,
                              child: Text(
                                dayLabel(_date),
                                key: ValueKey(_date.toIso8601String()),
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!isNew) ...[
                      const SizedBox(height: K.s48),
                      PressScale(
                        onTap: () async {
                          await widget.store
                              .removeExpense(widget.existing!.id);
                          if (mounted) Navigator.of(context).pop(true);
                        },
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline_rounded,
                                size: 20, color: ink.danger),
                            const SizedBox(width: K.s12),
                            Text('Delete expense',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(color: ink.danger)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, K.s16),
                child: BottomPill(
                  label: isNew ? 'Save expense' : 'Save changes',
                  icon: Icons.check_rounded,
                  onTap: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
