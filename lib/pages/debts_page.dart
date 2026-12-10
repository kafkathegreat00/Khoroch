// ignore_for_file: type=lint, deprecated_member_use
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';
import '../widgets/salu_icons.dart';

/// Who owes whom — one loud number (the net), then people.
/// Settle a whole person in one tap, undo from the toast.
class DebtsPage extends StatelessWidget {
  final Store store;
  const DebtsPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final open = store.debts.where((d) => !d.settled).toList();
        final settled = store.debts.where((d) => d.settled).toList();
        final people = <String, List<Debt>>{};
        for (final d in open) {
          people.putIfAbsent(d.person, () => []).add(d);
        }
        final names = people.keys.toList()
          ..sort((a, b) {
            double netOf(String n) => people[n]!.fold<double>(
                  0,
                  (s, d) => s +
                      (d.direction == DebtDirection.owedToMe
                          ? d.amount
                          : -d.amount),
                );
            return netOf(b).abs().compareTo(netOf(a).abs());
          });
        final owed = store.totalOwedToMe;
        final owe = store.totalIOwe;
        final net = owed - owe;
        final allSquare = open.isEmpty;

        return CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(K.s24, K.s24, K.s24, 0),
              sliver: SliverList.list(children: [
                StaggerIn(
                  index: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PEOPLE', style: theme.textTheme.labelSmall),
                      const SizedBox(height: K.s4),
                      RevealText(
                        text: 'Debts.',
                        style: theme.textTheme.displayLarge!,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s32),

                // ---- Net hero: the one loud thing ----
                StaggerIn(
                  index: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedSwitcher(
                        duration: K.med,
                        child: Text(
                          allSquare
                              ? 'ALL SQUARE'
                              : net >= 0
                                  ? 'YOU ARE AHEAD'
                                  : 'YOU OWE OVERALL',
                          key: ValueKey(allSquare
                              ? 'square'
                              : net >= 0
                                  ? 'ahead'
                                  : 'behind'),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: allSquare
                                ? ink.textMuted
                                : net >= 0
                                    ? ink.success
                                    : ink.danger,
                          ),
                        ),
                      ),
                      const SizedBox(height: K.s4),
                      AnimatedTaka(
                        value: net.abs(),
                        format: taka,
                        style: theme.textTheme.displayLarge!.copyWith(
                          fontSize: 64,
                          color: allSquare
                              ? ink.textMuted
                              : net >= 0
                                  ? ink.success
                                  : ink.danger,
                        ),
                      ),
                      const SizedBox(height: K.s16),
                      _SplitBar(owed: owed, owe: owe),
                      const SizedBox(height: K.s12),
                      Row(
                        children: [
                          Expanded(
                            child: _DirectionFigure(
                              label: 'Owed to you',
                              value: owed,
                              color: ink.success,
                              icon: SaluIconKind.arrowIn,
                              alignEnd: false,
                            ),
                          ),
                          Expanded(
                            child: _DirectionFigure(
                              label: 'You owe',
                              value: owe,
                              color: ink.danger,
                              icon: SaluIconKind.arrowOut,
                              alignEnd: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s24),
                StaggerIn(
                  index: 2,
                  child: PressScale(
                    shrink: 0.97,
                    onTap: () => Navigator.of(context).push(
                      KPageRoute<void>(
                        builder: (_) => DebtEditPage(store: store),
                      ),
                    ),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: ink.primary,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: ink.primary.withValues(alpha: 0.28),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SaluIcon(SaluIconKind.add, color: ink.onPrimary),
                          const SizedBox(width: K.s8),
                          Text(
                            'Add a debt',
                            style: TextStyle(
                              color: ink.onPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: K.s32),
              ]),
            ),
            if (open.isEmpty && settled.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      K.s32, 0, K.s32, K.s48),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: K.slow,
                        curve: K.ease,
                        builder: (context, t, child) => Transform.scale(
                          scale: 0.85 + 0.15 * t,
                          child: Opacity(
                              opacity: t.clamp(0.0, 1.0).toDouble(),
                              child: child),
                        ),
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: ink.surface,
                            shape: BoxShape.circle,
                          ),
                          child: SaluIcon(SaluIconKind.debts,
                              size: 40, color: ink.primary),
                        ),
                      ),
                      const SizedBox(height: K.s24),
                      Text('Nobody owes anybody.',
                          style: theme.textTheme.headlineMedium,
                          textAlign: TextAlign.center),
                      const SizedBox(height: K.s8),
                      Text(
                        'A clean slate. When money moves between you '
                        'and someone, say it with AI Voice — '
                        '“Rahim ke 500 taka dhar dilam” — or add it above.',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(K.s24, 0, K.s24, K.s48),
                sliver: SliverList.list(children: [
                  for (var i = 0; i < names.length; i++)
                    StaggerIn(
                      index: i + 3,
                      child: _PersonGroup(
                        store: store,
                        person: names[i],
                        debts: people[names[i]]!,
                      ),
                    ),
                  if (settled.isNotEmpty) ...[
                    const SizedBox(height: K.s16),
                    Text('SETTLED', style: theme.textTheme.labelSmall),
                    const SizedBox(height: K.s8),
                    for (final d in settled)
                      _DebtRow(store: store, debt: d),
                  ],
                ]),
              ),
          ],
        );
      },
    );
  }
}

/// Owed vs owe as one bar — the proportion is the story.
class _SplitBar extends StatelessWidget {
  final double owed;
  final double owe;
  const _SplitBar({required this.owed, required this.owe});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final total = owed + owe;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final owedW = total <= 0 ? w / 2 : w * (owed / total);
        return ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 10,
            child: Stack(
              children: [
                Container(color: ink.surface),
                if (total > 0) ...[
                  AnimatedContainer(
                    duration: K.slower,
                    curve: K.ease,
                    width: owedW,
                    color: ink.success,
                  ),
                  AnimatedPositioned(
                    duration: K.slower,
                    curve: K.ease,
                    left: owedW,
                    width: math.max(0, w - owedW),
                    top: 0,
                    bottom: 0,
                    child: Container(color: ink.danger),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DirectionFigure extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final SaluIconKind icon;
  final bool alignEnd;
  const _DirectionFigure({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.alignEnd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SaluIcon(icon, size: 16, color: color),
            const SizedBox(width: K.s4),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: K.s4),
        AnimatedTaka(
          value: value,
          format: taka,
          style: theme.textTheme.headlineMedium!.copyWith(fontSize: 24),
        ),
      ],
    );
  }
}

/// A person gets their own ink, derived from their name — same
/// person, same colour, every time.
Color _personInk(String person) {
  var hash = 0;
  for (final unit in person.toLowerCase().codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return Color(categoryInkPalette[hash % categoryInkPalette.length]);
}

class _PersonGroup extends StatelessWidget {
  final Store store;
  final String person;
  final List<Debt> debts;
  const _PersonGroup({
    required this.store,
    required this.person,
    required this.debts,
  });

  Future<void> _settleAll(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final before = List<Debt>.of(debts);
    HapticFeedback.mediumImpact();
    await store.settleDebtsForPerson(person);
    messenger.showSnackBar(
      SnackBar(
        content: Text('All settled with $person'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            for (final d in before) {
              await store.updateDebt(d);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final net = debts.fold<double>(
      0,
      (sum, d) =>
          sum + (d.direction == DebtDirection.owedToMe ? d.amount : -d.amount),
    );
    final personInk = _personInk(person);
    return Padding(
      padding: const EdgeInsets.only(bottom: K.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: personInk.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  person.isEmpty ? '?' : person[0].toUpperCase(),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(color: personInk, fontSize: 19),
                ),
              ),
              const SizedBox(width: K.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(person,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    Text(
                      net >= 0
                          ? 'owes you ${taka(net.abs())}'
                          : 'you owe ${taka(net.abs())}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: net >= 0 ? ink.success : ink.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              PressScale(
                shrink: 0.94,
                onTap: () => _settleAll(context),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: K.s16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ink.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SaluIcon(SaluIconKind.doneAll,
                          size: 17, color: ink.primary),
                      const SizedBox(width: K.s4),
                      Text('Settle all',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: ink.primary,
                          )),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: K.s8),
          for (final d in debts) _DebtRow(store: store, debt: d),
        ],
      ),
    );
  }
}

class _DebtRow extends StatelessWidget {
  final Store store;
  final Debt debt;
  const _DebtRow({required this.store, required this.debt});

  Future<void> _toggleSettled(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.mediumImpact();
    final nowSettled = !debt.settled;
    await store.updateDebt(debt.copyWith(
      settled: nowSettled,
      settledAt: nowSettled ? DateTime.now() : null,
      clearSettledAt: !nowSettled,
    ));
    messenger.showSnackBar(
      SnackBar(
        content: Text(nowSettled
            ? 'Settled with ${debt.person}'
            : 'Reopened — ${debt.person}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => store.updateDebt(debt),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final owedToMe = debt.direction == DebtDirection.owedToMe;
    return Dismissible(
      key: ValueKey(debt.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) async {
        final messenger = ScaffoldMessenger.of(context);
        await store.removeDebt(debt.id);
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Debt deleted'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => store.addDebt(debt),
            ),
          ),
        );
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: K.s24),
        child: SaluIcon(SaluIconKind.delete, color: ink.danger),
      ),
      child: PressScale(
        shrink: 0.985,
        onTap: () => Navigator.of(context).push(
          KPageRoute<void>(
            builder: (_) => DebtEditPage(store: store, existing: debt),
          ),
        ),
        child: AnimatedOpacity(
          duration: K.med,
          opacity: debt.settled ? 0.45 : 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(vertical: K.s4),
            decoration: BoxDecoration(
              border:
                  Border(bottom: BorderSide(color: ink.line, width: 1)),
            ),
            child: Row(
              children: [
                // 48dp target, 30dp visual circle.
                PressScale(
                  shrink: 0.85,
                  onTap: () => _toggleSettled(context),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: AnimatedContainer(
                        duration: K.med,
                        curve: K.ease,
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              debt.settled ? ink.success : Colors.transparent,
                          border: Border.all(
                            color: debt.settled ? ink.success : ink.surface2,
                            width: 1.8,
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: K.fast,
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(scale: anim, child: child),
                          child: debt.settled
                              ? SaluIcon(SaluIconKind.check,
                                  key: const ValueKey('done'),
                                  size: 18,
                                  color: ink.onPrimary)
                              : const SizedBox(
                                  key: ValueKey('open'),
                                  width: 18,
                                  height: 18),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: K.s4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        debt.note.isEmpty
                            ? (owedToMe
                                ? '${debt.person} owes you'
                                : 'You owe ${debt.person}')
                            : debt.note,
                        style: theme.textTheme.titleMedium?.copyWith(
                          decoration: debt.settled
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${owedToMe ? 'Owed to you' : 'You owe'} · '
                        '${dayLabel(debt.date)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                AnimatedTaka(
                  value: debt.amount,
                  format: taka,
                  style: theme.textTheme.titleMedium!.copyWith(
                    fontSize: 18,
                    color: owedToMe ? ink.success : ink.danger,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Add / edit a debt — dedicated full page.
class DebtEditPage extends StatefulWidget {
  final Store store;
  final Debt? existing;
  const DebtEditPage({super.key, required this.store, this.existing});

  @override
  State<DebtEditPage> createState() => _DebtEditPageState();
}

class _DebtEditPageState extends State<DebtEditPage> {
  late final TextEditingController _person;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late DebtDirection _direction;
  late DateTime _date;
  int _shakeTick = 0;
  bool _saving = false;

  bool get _isNew => widget.existing == null;
  double get _amountValue => double.tryParse(_amount.text.trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    final d = widget.existing;
    _person = TextEditingController(text: d?.person ?? '');
    _amount = TextEditingController(
      text: d == null
          ? ''
          : (d.amount == d.amount.roundToDouble()
              ? d.amount.round().toString()
              : d.amount.toString()),
    );
    _note = TextEditingController(text: d?.note ?? '');
    _direction = d?.direction ?? DebtDirection.owedToMe;
    _date = d?.date ?? DateTime.now();
    _person.addListener(_refresh);
    _amount.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _person.removeListener(_refresh);
    _amount.removeListener(_refresh);
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_person.text.trim().isEmpty || _amountValue <= 0) {
      HapticFeedback.heavyImpact();
      setState(() => _shakeTick++);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a person and an amount')),
      );
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final debt = Debt(
      id: widget.existing?.id ?? 'd${now.microsecondsSinceEpoch}',
      person: _person.text.trim(),
      amount: _amountValue,
      direction: _direction,
      note: _note.text.trim(),
      date: DateTime(_date.year, _date.month, _date.day),
      createdAt: widget.existing?.createdAt ?? now,
      settled: widget.existing?.settled ?? false,
      settledAt: widget.existing?.settledAt,
    );
    if (_isNew) {
      await widget.store.addDebt(debt);
    } else {
      await widget.store.updateDebt(debt);
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.heavyImpact();
    await widget.store.removeDebt(existing.id);
    if (!mounted) return;
    Navigator.of(context).pop(true);
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted — ${existing.person}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => widget.store.addDebt(existing),
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final owedToMe = _direction == DebtDirection.owedToMe;
    final accent = owedToMe ? ink.success : ink.danger;
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    // Autocomplete from people already in the book.
    final knownPeople = <String>{
      for (final d in widget.store.debts) d.person,
    }.where((p) {
      final q = _person.text.trim().toLowerCase();
      return p.toLowerCase() != q &&
          (q.isEmpty || p.toLowerCase().contains(q));
    }).take(6).toList();

    return Scaffold(
      body: AnimatedContainer(
        duration: K.med,
        curve: K.ease,
        color: Color.alphaBlend(accent.withValues(alpha: 0.05), ink.bg),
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
                        child: SaluIcon(SaluIconKind.back),
                      ),
                    ),
                    Text(_isNew ? 'New debt' : 'Edit debt',
                        style: theme.textTheme.titleMedium),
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
                      child: Segmented<DebtDirection>(
                        options: const [
                          (value: DebtDirection.owedToMe, label: 'Owed to me'),
                          (value: DebtDirection.iOwe, label: 'I owe'),
                        ],
                        selected: _direction,
                        onChanged: (v) => setState(() => _direction = v),
                      ),
                    ),
                    const SizedBox(height: K.s32),
                    StaggerIn(
                      index: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('PERSON', style: theme.textTheme.labelSmall),
                          TextField(
                            controller: _person,
                            autofocus: _isNew,
                            textCapitalization: TextCapitalization.words,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(fontSize: 17),
                            decoration: const InputDecoration(
                              hintText: 'Who? e.g. Rahim',
                            ),
                          ),
                          AnimatedSize(
                            duration: K.med,
                            curve: K.ease,
                            alignment: Alignment.topLeft,
                            child: knownPeople.isEmpty
                                ? const SizedBox.shrink()
                                : Padding(
                                    padding: const EdgeInsets.only(top: K.s12),
                                    child: SizedBox(
                                      height: 48,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: knownPeople.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(width: K.s8),
                                        itemBuilder: (context, i) {
                                          final p = knownPeople[i];
                                          final pInk = _personInk(p);
                                          return PressScale(
                                            shrink: 0.94,
                                            onTap: () {
                                              _person.text = p;
                                              _person.selection =
                                                  TextSelection.collapsed(
                                                      offset: p.length);
                                            },
                                            child: Container(
                                              alignment: Alignment.center,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: K.s16),
                                              decoration: BoxDecoration(
                                                color: ink.surface,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    width: 22,
                                                    height: 22,
                                                    alignment: Alignment.center,
                                                    decoration: BoxDecoration(
                                                      color: pInk.withValues(
                                                          alpha: 0.16),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Text(
                                                      p.isEmpty
                                                          ? '?'
                                                          : p[0].toUpperCase(),
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: pInk,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: K.s8),
                                                  Text(p,
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: ink.text,
                                                      )),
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
                          Text('AMOUNT', style: theme.textTheme.labelSmall),
                          const SizedBox(height: K.s4),
                          _Shake(
                            tick: _shakeTick,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                AnimatedDefaultTextStyle(
                                  duration: K.med,
                                  style: theme.textTheme.headlineMedium!
                                      .copyWith(color: accent, fontSize: 30),
                                  child: const Text('৳'),
                                ),
                                const SizedBox(width: K.s8),
                                Expanded(
                                  child: _PopAmountField(
                                    controller: _amount,
                                    cursorColor: accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AnimatedContainer(
                            duration: K.med,
                            curve: K.ease,
                            height: 2,
                            width: _amountValue > 0 ? 72 : 28,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(height: K.s12),
                          AnimatedSwitcher(
                            duration: K.fast,
                            child: Text(
                              _person.text.trim().isEmpty
                                  ? (owedToMe
                                      ? 'They will owe you this.'
                                      : 'You will owe them this.')
                                  : (owedToMe
                                      ? '${_person.text.trim()} will owe you '
                                          '${taka(_amountValue)}.'
                                      : 'You will owe ${_person.text.trim()} '
                                          '${taka(_amountValue)}.'),
                              key: ValueKey(
                                  '${_direction.name}-${_person.text.trim()}'),
                              style: theme.textTheme.bodySmall,
                            ),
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
                          Text('NOTE', style: theme.textTheme.labelSmall),
                          TextField(
                            controller: _note,
                            textCapitalization: TextCapitalization.sentences,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(fontSize: 17),
                            decoration: const InputDecoration(
                              hintText: 'Optional — what was it for?',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: K.s32),
                    StaggerIn(
                      index: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('WHEN', style: theme.textTheme.labelSmall),
                          const SizedBox(height: K.s12),
                          Row(
                            children: [
                              _DateChip(
                                label: 'Today',
                                selected: _isSameDay(_date, now),
                                color: accent,
                                onTap: () => setState(() => _date = now),
                              ),
                              const SizedBox(width: K.s8),
                              _DateChip(
                                label: 'Yesterday',
                                selected: _isSameDay(_date, yesterday),
                                color: accent,
                                onTap: () =>
                                    setState(() => _date = yesterday),
                              ),
                              const SizedBox(width: K.s8),
                              Expanded(
                                child: PressScale(
                                  shrink: 0.97,
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _date,
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime.now()
                                          .add(const Duration(days: 365)),
                                    );
                                    if (picked != null && mounted) {
                                      setState(() => _date = picked);
                                    }
                                  },
                                  child: Container(
                                    height: 48,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: K.s16),
                                    decoration: BoxDecoration(
                                      color: ink.surface,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SaluIcon(SaluIconKind.calendar,
                                            size: 18, color: ink.textMuted),
                                        const SizedBox(width: K.s8),
                                        Flexible(
                                          child: AnimatedSwitcher(
                                            duration: K.fast,
                                            child: Text(
                                              dayLabel(_date),
                                              key: ValueKey(
                                                  _date.toIso8601String()),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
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
                      PressScale(
                        shrink: 0.97,
                        onTap: _delete,
                        child: SizedBox(
                          height: 48,
                          child: Row(
                            children: [
                              SaluIcon(SaluIconKind.delete,
                                  size: 20, color: ink.danger),
                              const SizedBox(width: K.s12),
                              Text('Delete debt',
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(color: ink.danger)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, K.s16),
                child: BottomPill(
                  label: _amountValue > 0
                      ? 'Save ${taka(_amountValue)}'
                      : (_isNew ? 'Save debt' : 'Save changes'),
                  icon: SaluIconKind.check,
                  busy: _saving,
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

/// Serif amount, each digit pops as it lands (transparent field on top).
class _PopAmountField extends StatelessWidget {
  final TextEditingController controller;
  final Color cursorColor;
  const _PopAmountField({required this.controller, required this.cursorColor});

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
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              for (var i = 0; i < display.length; i++)
                TweenAnimationBuilder<double>(
                  key: ValueKey('${display.length - i}-${display[i]}'),
                  tween: Tween(begin: 0, end: 1),
                  duration: K.med,
                  curve: K.ease,
                  builder: (context, t, child) => Transform.translate(
                    offset: Offset(0, 10 * (1 - t)),
                    child: Transform.scale(
                      scale: 0.82 + 0.18 * t,
                      alignment: Alignment.bottomCenter,
                      child: Opacity(
                          opacity: t.clamp(0.0, 1.0).toDouble(), child: child),
                    ),
                  ),
                  child: Text(
                    display[i],
                    style: style.copyWith(
                      color: text.isEmpty ? ink.textMuted : ink.text,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Positioned.fill(
          child: TextField(
            controller: controller,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              LengthLimitingTextInputFormatter(10),
            ],
            cursorColor: cursorColor,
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
      ],
    );
  }
}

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
