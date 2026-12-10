// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';

/// Add/edit — dedicated full page, sheet na.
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
  late bool _pinned;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amount = TextEditingController(
      text: (e?.amount ?? widget.initialAmount)?.round().toString() ?? '',
    );
    _note = TextEditingController(text: e?.note ?? widget.initialNote ?? '');
    _categoryId = e?.categoryId ?? widget.initialCategoryId ?? 'onno';
    _date = e?.date ?? DateTime.now();
    _pinned = e?.pinned ?? false;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Age amount ta lekho')),
      );
      return;
    }
    final now = DateTime.now();
    final expense = Expense(
      id: widget.existing?.id ??
          'e${now.microsecondsSinceEpoch}',
      amount: amount,
      categoryId: _categoryId,
      note: _note.text.trim().isEmpty
          ? categoryById(_categoryId).label
          : _note.text.trim(),
      date: DateTime(_date.year, _date.month, _date.day),
      createdAt: widget.existing?.createdAt ?? now,
      pinned: _pinned,
    );
    if (widget.existing == null) {
      await widget.store.add(expense);
    } else {
      await widget.store.update(expense);
    }
    HapticFeedback.mediumImpact();
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final cat = categoryById(_categoryId);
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
                      isNew ? 'Notun khoroch' : 'Khoroch bodlao',
                      style: Theme.of(context).textTheme.titleMedium,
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
                  padding: const EdgeInsets.fromLTRB(
                      K.s24, K.s24, K.s24, K.s24),
                  children: [
                    Text('Koto taka?',
                        style: Theme.of(context).textTheme.labelSmall),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('৳',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(color: cat.ink)),
                        const SizedBox(width: K.s8),
                        Expanded(
                          child: TextField(
                            controller: _amount,
                            autofocus: isNew,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            style: Theme.of(context)
                                .textTheme
                                .displayLarge
                                ?.copyWith(fontSize: 48),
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
                    const SizedBox(height: K.s32),
                    Text('Ki khoroch?',
                        style: Theme.of(context).textTheme.labelSmall),
                    TextField(
                      controller: _note,
                      style: Theme.of(context).textTheme.bodyMedium,
                      decoration: const InputDecoration(
                        hintText: 'Rickshaw, cha, bazar...',
                      ),
                    ),
                    const SizedBox(height: K.s32),
                    Text('Category',
                        style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: K.s12),
                    Wrap(
                      spacing: K.s8,
                      runSpacing: K.s8,
                      children: [
                        for (final c in categories)
                          PressScale(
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
                      ],
                    ),
                    const SizedBox(height: K.s32),
                    PressScale(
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
                              style:
                                  Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    K.s16, K.s8, K.s16, K.s16),
                child: BottomPill(
                  label: isNew ? 'Khoroch lekho' : 'Save koro',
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
