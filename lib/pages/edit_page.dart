// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/parser.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/category_picker.dart';
import '../widgets/motion.dart';
import '../widgets/poster.dart';
import '../widgets/salu_icons.dart';

/// Add / edit expense — dedicated full page, English UI.
/// One loud thing: the amount, in huge serif.
/// Form spacing (Salman's system, in all apps): label → input 8px,
/// between inputs 20px, content groups 24px, helper 4px.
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
  late String _categoryId;
  late DateTime _date;
  bool _pinned = false;

  Store get store => widget.store;
  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amount = TextEditingController(
      text: e != null
          ? e.amount.round().toString()
          : (widget.initialAmount != null
              ? widget.initialAmount!.round().toString()
              : ''),
    );
    _note = TextEditingController(
      text: e?.note ?? widget.initialNote ?? '',
    );
    _categoryId = e?.categoryId ??
        widget.initialCategoryId ??
        extractCategoryId(_note.text);
    if (!store.categories.any((c) => c.id == _categoryId)) {
      _categoryId = 'other';
    }
    _date = e?.date ?? DateTime.now();
    _pinned = e?.pinned ?? false;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      HapticFeedback.selectionClick();
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    final amount =
        double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add an amount first.')),
      );
      return;
    }
    final note = _note.text.trim().isEmpty
        ? store.categoryById(_categoryId).label
        : cleanNote(_note.text.trim());
    final now = DateTime.now();
    if (_editing) {
      await store.updateExpense(widget.existing!.copyWith(
        amount: amount,
        categoryId: _categoryId,
        note: note,
        date: _date,
        pinned: _pinned,
      ));
    } else {
      await store.addExpense(Expense(
        id: 'e${now.microsecondsSinceEpoch}',
        amount: amount,
        categoryId: _categoryId,
        note: note,
        date: _date,
        createdAt: now,
        pinned: _pinned,
      ));
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final e = widget.existing;
    if (e == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this expense?'),
        content: Text('${e.note} · ${taka(e.amount)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: InkTone.of(context).danger,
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
    final category = store.categoryById(_categoryId);
    return Scaffold(
      appBar: AppBar(
        leading: PressScale(
          onTap: () => Navigator.of(context).pop(),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Container(
              decoration: BoxDecoration(
                color: ink.surface,
                shape: BoxShape.circle,
              ),
              child: SaluIcon(SaluIconKind.back, size: 20, color: ink.text),
            ),
          ),
        ),
        title: Text(_editing ? 'Edit expense' : 'New expense'),
        actions: [
          if (_editing)
            PressScale(
              onTap: _delete,
              child: Padding(
                padding: const EdgeInsets.only(right: K.s16),
                child:
                    SaluIcon(SaluIconKind.delete, size: 22, color: ink.danger),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(K.s24, K.s8, K.s24, K.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The amount — the loud thing on this page.
                    FadeSlideIn(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '৳',
                            style: theme.textTheme.displayMedium?.copyWith(
                              fontSize: 40,
                              color: category.ink,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: TextField(
                              controller: _amount,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              style: theme.textTheme.displayLarge?.copyWith(
                                fontSize: 76,
                                height: 1,
                              ),
                              decoration: InputDecoration(
                                hintText: '0',
                                hintStyle:
                                    theme.textTheme.displayLarge?.copyWith(
                                  fontSize: 76,
                                  color: ink.textMuted.withValues(alpha: 0.4),
                                ),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Hairline(color: category.ink, height: 2),
                    const SizedBox(height: K.s24),
                    // Title.
                    Text('TITLE',
                        style: theme.textTheme.labelMedium?.copyWith(
                          letterSpacing: 2.5,
                          fontSize: 11,
                        )),
                    const SizedBox(height: K.s8),
                    TextField(
                      controller: _note,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Tea, Rickshaw fare…',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Short and clean — the AI keeps it tidy.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: K.s20),
                    // Category.
                    Text('CATEGORY',
                        style: theme.textTheme.labelMedium?.copyWith(
                          letterSpacing: 2.5,
                          fontSize: 11,
                        )),
                    const SizedBox(height: K.s8),
                    CategoryPicker(
                      store: store,
                      selectedId: _categoryId,
                      onChanged: (id) {
                        HapticFeedback.selectionClick();
                        setState(() => _categoryId = id);
                      },
                    ),
                    const SizedBox(height: K.s20),
                    // Date.
                    Text('DATE',
                        style: theme.textTheme.labelMedium?.copyWith(
                          letterSpacing: 2.5,
                          fontSize: 11,
                        )),
                    const SizedBox(height: K.s8),
                    PressScale(
                      onTap: _pickDate,
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: K.s16),
                        decoration: BoxDecoration(
                          color: ink.surface,
                          borderRadius: BorderRadius.circular(K.r16),
                          border: Border.all(color: ink.line),
                        ),
                        child: Row(
                          children: [
                            SaluIcon(SaluIconKind.calendar,
                                size: 20, color: ink.primary),
                            const SizedBox(width: K.s12),
                            Text(
                              dayLabel(_date),
                              style: theme.textTheme.titleMedium,
                            ),
                            const Spacer(),
                            Text(
                              '${_date.day} ${_month(_date.month)} ${_date.year}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: ink.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: K.s20),
                    // Pin.
                    PressScale(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _pinned = !_pinned);
                      },
                      child: Row(
                        children: [
                          SaluIcon(
                            _pinned ? SaluIconKind.pin : SaluIconKind.pin,
                            size: 22,
                            color: _pinned ? ink.accent : ink.textMuted,
                            active: _pinned,
                          ),
                          const SizedBox(width: K.s12),
                          Text('Pin to the top',
                              style: theme.textTheme.titleMedium),
                          const Spacer(),
                          Switch.adaptive(
                            value: _pinned,
                            activeColor: ink.primary,
                            onChanged: (v) => setState(() => _pinned = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: K.s24),
                    // Art strip — a little poster at the bottom.
                    ClipRRect(
                      borderRadius: BorderRadius.circular(K.r20),
                      child: const SizedBox(
                        height: 110,
                        width: double.infinity,
                        child: ArtImage(
                          'assets/art/hero_poster.svg',
                          fit: BoxFit.cover,
                          height: 110,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            BottomPill(
              label: _editing ? 'Save changes' : 'Save expense',
              icon: SaluIconKind.check,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

String _month(int m) => const [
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
    ][m - 1];
