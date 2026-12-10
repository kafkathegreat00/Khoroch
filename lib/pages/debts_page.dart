// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';

/// Who owes whom — per person, settle with one tap.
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
        // Group open debts per person with a net figure.
        final people = <String, List<Debt>>{};
        for (final d in open) {
          people.putIfAbsent(d.person, () => []).add(d);
        }
        final names = people.keys.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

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
                const SizedBox(height: K.s24),
                StaggerIn(
                  index: 1,
                  child: Row(
                    children: [
                      Expanded(
                        child: _SummaryCard(
                          label: 'Owed to you',
                          value: store.totalOwedToMe,
                          color: ink.success,
                          icon: Icons.south_west_rounded,
                        ),
                      ),
                      const SizedBox(width: K.s12),
                      Expanded(
                        child: _SummaryCard(
                          label: 'You owe',
                          value: store.totalIOwe,
                          color: ink.danger,
                          icon: Icons.north_east_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s16),
                StaggerIn(
                  index: 2,
                  child: PressScale(
                    onTap: () => Navigator.of(context).push(
                      fadeSlideRoute(DebtEditPage(store: store)),
                    ),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: ink.surface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, color: ink.primary),
                          const SizedBox(width: K.s8),
                          Text('Add a debt',
                              style: theme.textTheme.titleMedium),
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
                  padding: const EdgeInsets.all(K.s32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.handshake_outlined,
                          size: 46, color: ink.textMuted),
                      const SizedBox(height: K.s16),
                      Text('No debts',
                          style: theme.textTheme.headlineMedium),
                      const SizedBox(height: K.s8),
                      Text(
                        'Say “Rahim ke 500 taka dhar dilam” with AI Voice, '
                        'or add one above.',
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
                    const SizedBox(height: K.s32),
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

class _SummaryCard extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final IconData icon;
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.08), ink.surface),
        borderRadius: BorderRadius.circular(K.r16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: K.s8),
              Text(label, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: K.s8),
          AnimatedTaka(
            value: value,
            format: taka,
            style: theme.textTheme.headlineMedium!.copyWith(fontSize: 26),
          ),
        ],
      ),
    );
  }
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

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final net = debts.fold<double>(
      0,
      (sum, d) =>
          sum + (d.direction == DebtDirection.owedToMe ? d.amount : -d.amount),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: K.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ink.surface,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  person.isEmpty ? '?' : person[0].toUpperCase(),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: K.s12),
              Expanded(
                child: Text(person, style: theme.textTheme.titleMedium),
              ),
              AnimatedTaka(
                value: net.abs(),
                format: taka,
                style: theme.textTheme.titleMedium!.copyWith(
                  color: net >= 0 ? ink.success : ink.danger,
                ),
              ),
              const SizedBox(width: K.s4),
              Text(net >= 0 ? 'to you' : 'you owe',
                  style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: K.s4),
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
    HapticFeedback.mediumImpact();
    final nowSettled = !debt.settled;
    await store.updateDebt(debt.copyWith(
      settled: nowSettled,
      settledAt: nowSettled ? DateTime.now() : null,
      clearSettledAt: !nowSettled,
    ));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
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
        await store.removeDebt(debt.id);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Debt deleted'),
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
        child: Icon(Icons.delete_outline_rounded, color: ink.danger),
      ),
      child: PressScale(
        onTap: () => Navigator.of(context).push(
          fadeSlideRoute(DebtEditPage(store: store, existing: debt)),
        ),
        child: AnimatedOpacity(
          duration: K.med,
          opacity: debt.settled ? 0.45 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: K.s12),
            decoration: BoxDecoration(
              border:
                  Border(bottom: BorderSide(color: ink.line, width: 1)),
            ),
            child: Row(
              children: [
                PressScale(
                  shrink: 0.85,
                  onTap: () => _toggleSettled(context),
                  child: AnimatedContainer(
                    duration: K.med,
                    curve: Curves.easeOutBack,
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: debt.settled ? ink.success : Colors.transparent,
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
                          ? const Icon(Icons.check_rounded,
                              key: ValueKey('done'),
                              size: 18,
                              color: Colors.white)
                          : const SizedBox(
                              key: ValueKey('open'), width: 18, height: 18),
                    ),
                  ),
                ),
                const SizedBox(width: K.s12),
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
                        '${owedToMe ? 'Owed to you' : 'You owe'} · ${dayLabel(debt.date)}',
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

  @override
  void initState() {
    super.initState();
    final d = widget.existing;
    _person = TextEditingController(text: d?.person ?? '');
    _amount =
        TextEditingController(text: d?.amount.round().toString() ?? '');
    _note = TextEditingController(text: d?.note ?? '');
    _direction = d?.direction ?? DebtDirection.owedToMe;
    _date = d?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amount.text.trim());
    if (_person.text.trim().isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a person and an amount')),
      );
      return;
    }
    final now = DateTime.now();
    final debt = Debt(
      id: widget.existing?.id ?? 'd${now.microsecondsSinceEpoch}',
      person: _person.text.trim(),
      amount: amount,
      direction: _direction,
      note: _note.text.trim(),
      date: DateTime(_date.year, _date.month, _date.day),
      createdAt: widget.existing?.createdAt ?? now,
      settled: widget.existing?.settled ?? false,
      settledAt: widget.existing?.settledAt,
    );
    if (widget.existing == null) {
      await widget.store.addDebt(debt);
    } else {
      await widget.store.updateDebt(debt);
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final isNew = widget.existing == null;
    return Scaffold(
      body: SafeArea(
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
                  Text(isNew ? 'New debt' : 'Edit debt',
                      style: theme.textTheme.titleMedium),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.fromLTRB(K.s24, K.s24, K.s24, K.s24),
                children: [
                  Segmented<DebtDirection>(
                    options: const [
                      (value: DebtDirection.owedToMe, label: 'Owed to me'),
                      (value: DebtDirection.iOwe, label: 'I owe'),
                    ],
                    selected: _direction,
                    onChanged: (v) => setState(() => _direction = v),
                  ),
                  const SizedBox(height: K.s32),
                  Text('PERSON', style: theme.textTheme.labelSmall),
                  TextField(
                    controller: _person,
                    autofocus: isNew,
                    textCapitalization: TextCapitalization.words,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 17),
                    decoration: const InputDecoration(
                      hintText: 'Who? e.g. Rahim',
                    ),
                  ),
                  const SizedBox(height: K.s32),
                  Text('AMOUNT', style: theme.textTheme.labelSmall),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('৳',
                          style: theme.textTheme.headlineMedium
                              ?.copyWith(color: ink.primary)),
                      const SizedBox(width: K.s8),
                      Expanded(
                        child: TextField(
                          controller: _amount,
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
                  const SizedBox(height: K.s32),
                  Text('NOTE', style: theme.textTheme.labelSmall),
                  TextField(
                    controller: _note,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 17),
                    decoration: const InputDecoration(
                      hintText: 'Optional — what was it for?',
                    ),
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
                      if (picked != null) setState(() => _date = picked);
                    },
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today_outlined,
                            size: 20, color: ink.textMuted),
                        const SizedBox(width: K.s12),
                        Text(dayLabel(_date),
                            style: theme.textTheme.titleMedium),
                      ],
                    ),
                  ),
                  if (!isNew) ...[
                    const SizedBox(height: K.s48),
                    PressScale(
                      onTap: () async {
                        await widget.store.removeDebt(widget.existing!.id);
                        if (mounted) Navigator.of(context).pop(true);
                      },
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 20, color: ink.danger),
                          const SizedBox(width: K.s12),
                          Text('Delete debt',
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
              padding: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, K.s16),
              child: BottomPill(
                label: isNew ? 'Save debt' : 'Save changes',
                icon: Icons.check_rounded,
                onTap: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
