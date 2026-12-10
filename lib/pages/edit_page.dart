// ignore_for_file: type=lint, deprecated_member_use
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/category_picker.dart';
import '../widgets/motion.dart';

/// Add / edit expense — dedicated full page, English UI.
/// One loud thing: the amount, in the category's own ink.
/// Category choice is a real grid of 48dp+ targets (CategoryGrid) —
/// selection is unmistakable and "+ New" creates inline.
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
  int _shakeTick = 0;
  bool _saving = false;

  bool get _isNew => widget.existing == null;
  double get _amountValue => double.tryParse(_amount.text.trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final initial = e?.amount ?? widget.initialAmount;
    _amount = TextEditingController(
      text: initial == null
          ? ''
          : (initial == initial.roundToDouble()
              ? initial.round().toString()
              : initial.toString()),
    );
    _note = TextEditingController(text: e?.note ?? widget.initialNote ?? '');
    _categoryId = e?.categoryId ?? widget.initialCategoryId ?? 'other';
    _date = e?.date ?? DateTime.now();
    _pinned = e?.pinned ?? false;
    _amount.addListener(_onAmountChanged);
    _note.addListener(_onNoteChanged);
  }

  void _onAmountChanged() {
    if (mounted) setState(() {});
  }

  void _onNoteChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amount.removeListener(_onAmountChanged);
    _note.removeListener(_onNoteChanged);
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = _amountValue;
    if (amount <= 0) {
      HapticFeedback.heavyImpact();
      setState(() => _shakeTick++);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an amount first')),
      );
      return;
    }
    setState(() => _saving = true);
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
    if (_isNew) {
      await widget.store.addExpense(expense);
    } else {
      await widget.store.updateExpense(expense);
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.heavyImpact();
    await widget.store.removeExpense(existing.id);
    if (!mounted) return;
    Navigator.of(context).pop(true);
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted — ${existing.note}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => widget.store.addExpense(existing),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    // Rebuild when categories change (e.g. "+ New" just created one)
    // so the grid and the selected ink are always current.
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final cat = widget.store.categoryById(_categoryId);
        final now = DateTime.now();
        final yesterday = now.subtract(const Duration(days: 1));
        final suggestions = widget.store.recentNotes
            .where((n) =>
                n.trim().isNotEmpty &&
                n.toLowerCase() != _note.text.trim().toLowerCase() &&
                (_note.text.trim().isEmpty ||
                    n.toLowerCase().contains(_note.text.trim().toLowerCase())))
            .take(6)
            .toList();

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
                          _isNew ? 'New expense' : 'Edit expense',
                          style: theme.textTheme.titleMedium,
                        ),
                        const Spacer(),
                        PressScale(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _pinned = !_pinned);
                          },
                          child: SizedBox(
                            height: 48,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedSwitcher(
                                  duration: K.fast,
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(
                                          scale: anim, child: child),
                                  child: Icon(
                                    _pinned
                                        ? Icons.push_pin_rounded
                                        : Icons.push_pin_outlined,
                                    key: ValueKey(_pinned),
                                    color: _pinned ? cat.ink : ink.textMuted,
                                  ),
                                ),
                                const SizedBox(width: K.s4),
                                AnimatedDefaultTextStyle(
                                  duration: K.fast,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _pinned ? cat.ink : ink.textMuted,
                                  ),
                                  child:
                                      Text(_pinned ? 'Pinned' : 'Pin'),
                                ),
                              ],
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
                        StaggerIn(
                          index: 0,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('AMOUNT',
                                  style: theme.textTheme.labelSmall),
                              const SizedBox(height: K.s4),
                              _Shake(
                                tick: _shakeTick,
                                child: _DigitAmountField(
                                  controller: _amount,
                                  autofocus: _isNew,
                                  inkColor: cat.ink,
                                ),
                              ),
                              AnimatedContainer(
                                duration: K.med,
                                curve: K.ease,
                                height: 2,
                                width: _amountValue > 0 ? 72 : 28,
                                decoration: BoxDecoration(
                                  color: cat.ink,
                                  borderRadius: BorderRadius.circular(999),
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
                                textCapitalization:
                                    TextCapitalization.sentences,
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(fontSize: 17),
                                decoration: const InputDecoration(
                                  hintText: 'Rickshaw, tea, groceries…',
                                ),
                              ),
                              AnimatedSize(
                                duration: K.med,
                                curve: K.ease,
                                alignment: Alignment.topLeft,
                                child: suggestions.isEmpty
                                    ? const SizedBox.shrink()
                                    : Padding(
                                        padding:
                                            const EdgeInsets.only(top: K.s12),
                                        child: SizedBox(
                                          height: 48,
                                          child: ListView.separated(
                                            scrollDirection: Axis.horizontal,
                                            itemCount: suggestions.length,
                                            separatorBuilder: (_, __) =>
                                                const SizedBox(width: K.s8),
                                            itemBuilder: (context, i) {
                                              final s = suggestions[i];
                                              return PressScale(
                                                shrink: 0.94,
                                                onTap: () {
                                                  _note.text = s;
                                                  _note.selection =
                                                      TextSelection.collapsed(
                                                          offset: s.length);
                                                },
                                                child: Container(
                                                  alignment: Alignment.center,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                          horizontal: K.s16),
                                                  decoration: BoxDecoration(
                                                    color: ink.surface,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                          Icons
                                                              .history_rounded,
                                                          size: 15,
                                                          color: ink.textMuted),
                                                      const SizedBox(
                                                          width: K.s4),
                                                      Text(
                                                        s,
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: ink.text,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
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
                              Row(
                                children: [
                                  Text('CATEGORY',
                                      style: theme.textTheme.labelSmall),
                                  const SizedBox(width: K.s8),
                                  AnimatedSwitcher(
                                    duration: K.fast,
                                    child: Text(
                                      cat.label,
                                      key: ValueKey(cat.id),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: cat.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: K.s12),
                              CategoryGrid(
                                store: widget.store,
                                selectedId: _categoryId,
                                onChanged: (id) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _categoryId = id);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: K.s32),
                        StaggerIn(
                          index: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('WHEN',
                                  style: theme.textTheme.labelSmall),
                              const SizedBox(height: K.s12),
                              Row(
                                children: [
                                  _DateChip(
                                    label: 'Today',
                                    selected: _isSameDay(_date, now),
                                    color: cat.ink,
                                    onTap: () =>
                                        setState(() => _date = now),
                                  ),
                                  const SizedBox(width: K.s8),
                                  _DateChip(
                                    label: 'Yesterday',
                                    selected: _isSameDay(_date, yesterday),
                                    color: cat.ink,
                                    onTap: () =>
                                        setState(() => _date = yesterday),
                                  ),
                                  const SizedBox(width: K.s8),
                                  Expanded(
                                    child: PressScale(
                                      shrink: 0.97,
                                      onTap: _pickDate,
                                      child: Container(
                                        height: 48,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: K.s16),
                                        decoration: BoxDecoration(
                                          color: ink.surface,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                                Icons
                                                    .calendar_today_outlined,
                                                size: 18,
                                                color: ink.textMuted),
                                            const SizedBox(width: K.s8),
                                            Flexible(
                                              child: AnimatedSwitcher(
                                                duration: K.fast,
                                                child: Text(
                                                  dayLabel(_date),
                                                  key: ValueKey(
                                                      _date.toIso8601String()),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontWeight:
                                                        FontWeight.w700,
                                                    color: ink.text,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (!_isNew) ...[
                          const SizedBox(height: K.s48),
                          StaggerIn(
                            index: 4,
                            child: PressScale(
                              shrink: 0.97,
                              onTap: _delete,
                              child: SizedBox(
                                height: 48,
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
                      label: _amountValue > 0
                          ? 'Save ${taka(_amountValue)}'
                          : (_isNew ? 'Save expense' : 'Save changes'),
                      icon: Icons.check_rounded,
                      busy: _saving,
                      onTap: _save,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DateChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _DateChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return PressScale(
      shrink: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: K.fast,
        curve: K.ease,
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: K.s16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : ink.surface,
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedDefaultTextStyle(
          duration: K.fast,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : ink.text,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

/// Large serif amount where every digit lands with a small pop.
/// The real TextField sits on top with transparent glyphs, so input,
/// cursor and keyboard behave normally while the display animates.
class _DigitAmountField extends StatelessWidget {
  final TextEditingController controller;
  final bool autofocus;
  final Color inkColor;
  const _DigitAmountField({
    required this.controller,
    required this.autofocus,
    required this.inkColor,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.displayLarge!.copyWith(fontSize: 56);
    final text = controller.text;
    final display = text.isEmpty ? '0' : text;
    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            AnimatedDefaultTextStyle(
              duration: K.med,
              style: theme.textTheme.headlineMedium!
                  .copyWith(color: inkColor, fontSize: 30),
              child: const Text('৳'),
            ),
            const SizedBox(width: K.s8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    for (var i = 0; i < display.length; i++)
                      _PopDigit(
                        // Keyed from the right so existing digits keep
                        // their identity; only the new one pops.
                        key: ValueKey(
                            '${display.length - i}-${display[i]}'),
                        char: display[i],
                        style: style.copyWith(
                          color: text.isEmpty ? ink.textMuted : ink.text,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Positioned.fill(
          child: Padding(
            // Sit the invisible field over the digits (past the ৳).
            padding: const EdgeInsets.only(left: 34),
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                LengthLimitingTextInputFormatter(10),
              ],
              cursorColor: inkColor,
              style: style.copyWith(color: Colors.transparent),
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PopDigit extends StatelessWidget {
  final String char;
  final TextStyle style;
  const _PopDigit({super.key, required this.char, required this.style});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(char, style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: K.med,
      curve: K.ease,
      builder: (context, t, child) => Transform.translate(
        offset: Offset(0, 10 * (1 - t)),
        child: Transform.scale(
          scale: 0.82 + 0.18 * t,
          alignment: Alignment.bottomCenter,
          child: Opacity(opacity: t.clamp(0.0, 1.0).toDouble(), child: child),
        ),
      ),
      child: Text(char, style: style),
    );
  }
}

/// One short shake when saving without an amount. Replays per tick.
class _Shake extends StatelessWidget {
  final int tick;
  final Widget child;
  const _Shake({required this.tick, required this.child});

  @override
  Widget build(BuildContext context) {
    if (tick == 0 || MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(tick),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: K.ease,
      builder: (context, t, child) {
        final dx = math.sin(t * math.pi * 5) * 8 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: child,
    );
  }
}
