// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/parser.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/category_picker.dart';
import '../widgets/motion.dart';

/// Add / edit expense — a standard iOS form on a dedicated page.
/// Cancel left, Save right, both always visible. Delete is a
/// labelled red button at the bottom when editing — never hidden
/// behind a long-press or an icon only.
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

  double get _amountValue =>
      double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;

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
    _amount.addListener(() {
      if (mounted) setState(() {});
    });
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
    final amount = _amountValue;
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
    final canSave = _amountValue > 0;
    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel',
              style: theme.textTheme.bodyMedium?.copyWith(color: ink.primary)),
        ),
        leadingWidth: 80,
        title: Text(_editing ? 'Edit expense' : 'New expense'),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: canSave ? _save : null,
            child: Text('Save',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: canSave ? ink.primary : ink.textMuted,
                  fontWeight: FontWeight.w600,
                )),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: K.s24),
          children: [
            // ---- Amount ----
            const SectionLabel('Amount'),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: K.s16),
              padding: const EdgeInsets.symmetric(
                  horizontal: K.s16, vertical: K.s12),
              decoration: BoxDecoration(
                color: ink.surface,
                borderRadius: BorderRadius.circular(K.r16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    '৳',
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontSize: 34,
                      color: ink.primary,
                    ),
                  ),
                  const SizedBox(width: K.s8),
                  Expanded(
                    child: TextField(
                      controller: _amount,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      autofocus: !_editing,
                      style: theme.textTheme.displayMedium,
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: theme.textTheme.displayMedium?.copyWith(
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
            // ---- Title ----
            const SectionLabel('Title'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: K.s16),
              child: TextField(
                controller: _note,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Tea, Rickshaw fare…',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: K.s16, top: K.s4),
              child: Text(
                'Short and clean — the AI keeps it tidy.',
                style: theme.textTheme.bodySmall,
              ),
            ),
            // ---- Category ----
            const SectionLabel('Category'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: K.s16),
              child: CategoryPicker(
                store: store,
                selectedId: _categoryId,
                onChanged: (id) {
                  HapticFeedback.selectionClick();
                  setState(() => _categoryId = id);
                },
              ),
            ),
            // ---- Date ----
            const SectionLabel('Date'),
            GroupCard(
              children: [
                PressScale(
                  onTap: _pickDate,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: K.s16, vertical: 14),
                    child: Row(
                      children: [
                        AppIcon(CupertinoIcons.calendar,
                            size: 20, color: ink.primary),
                        const SizedBox(width: K.s12),
                        Text(dayLabel(_date),
                            style: theme.textTheme.bodyMedium),
                        const Spacer(),
                        Text(
                          '${_date.day} ${_month(_date.month)} ${_date.year}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: ink.textMuted,
                          ),
                        ),
                        const SizedBox(width: K.s4),
                        AppIcon(CupertinoIcons.chevron_right,
                            size: 16, color: ink.textMuted),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: K.s16, vertical: 14),
                  child: Row(
                    children: [
                      AppIcon(CupertinoIcons.pin,
                          size: 20, color: ink.textMuted),
                      const SizedBox(width: K.s12),
                      Text('Pin to the top', style: theme.textTheme.bodyMedium),
                      const Spacer(),
                      Switch.adaptive(
                        value: _pinned,
                        activeColor: ink.primary,
                        onChanged: (v) => setState(() => _pinned = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // ---- Save / Delete: always visible, always labelled ----
            const SizedBox(height: K.s24),
            BottomPill(
              label: _editing ? 'Save changes' : 'Save expense',
              icon: CupertinoIcons.check_mark,
              enabled: canSave,
              onPressed: _save,
            ),
            if (_editing) ...[
              const SizedBox(height: K.s12),
              Center(
                child: TextButton(
                  onPressed: _delete,
                  child: Text('Delete expense',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: ink.danger)),
                ),
              ),
            ],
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
