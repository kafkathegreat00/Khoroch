// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';
import '../widgets/poster.dart';
import '../widgets/salu_icons.dart';

/// Who owes whom — one loud number (the net), then people.
/// Person names in huge type, a thin settle line under each.
/// Settle a whole person in one tap, undo from the toast.
class DebtsPage extends StatefulWidget {
  final Store store;
  const DebtsPage({super.key, required this.store});

  @override
  State<DebtsPage> createState() => _DebtsPageState();
}

class _DebtsPageState extends State<DebtsPage> {
  final _person = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DebtDirection _direction = DebtDirection.owedToMe;
  bool _showForm = false;

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Store get store => widget.store;

  void _snack(String message, {VoidCallback? onUndo}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 6),
        action: onUndo == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: onUndo),
      ),
    );
  }

  Future<void> _addDebt() async {
    final person = _person.text.trim();
    final amount =
        double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;
    if (person.isEmpty || amount <= 0) {
      _snack('Add a person and an amount first.');
      return;
    }
    final now = DateTime.now();
    final debt = Debt(
      id: 'd${now.microsecondsSinceEpoch}',
      person: person,
      amount: amount,
      direction: _direction,
      note: _note.text.trim().isEmpty
          ? (_direction == DebtDirection.owedToMe
              ? 'Loan to $person'
              : 'Borrowed from $person')
          : _note.text.trim(),
      date: now,
      createdAt: now,
    );
    await store.addDebt(debt);
    HapticFeedback.mediumImpact();
    _person.clear();
    _amount.clear();
    _note.clear();
    setState(() => _showForm = false);
    _snack('Debt saved', onUndo: () => store.removeDebt(debt.id));
  }

  Future<void> _settle(String person, List<Debt> debts) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Settle with $person?'),
        content: Text(
            '${debts.length} ${debts.length == 1 ? 'debt' : 'debts'} · ${taka(debts.fold<double>(0, (s, d) => s + d.amount))}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: InkTone.of(context).primary,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Settle'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await store.settleDebtsForPerson(person);
    HapticFeedback.mediumImpact();
    if (mounted) {
      _snack('Settled with $person', onUndo: () async {
        for (final d in debts) {
          await store.updateDebt(d.copyWith(settled: false));
        }
      });
    }
  }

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
        final net = store.totalOwedToMe - store.totalIOwe;
        return Scaffold(
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(K.s24, K.s16, K.s24, 0),
                  sliver: SliverList.list(children: [
                    const ArtSectionHeader(
                      art: 'assets/art/debts_banner.svg',
                      eyebrow: 'Debts',
                      title: 'Who owes\nwhom.',
                      subtitle:
                          'Lend, borrow, settle — every taka accounted for.',
                    ),
                    const SizedBox(height: K.s24),
                    // The net, in huge type.
                    Text(
                      net >= 0 ? 'COMING BACK' : 'GOING OUT',
                      style: theme.textTheme.labelMedium?.copyWith(
                        letterSpacing: 2.5,
                        fontSize: 11,
                        color: ink.accent,
                      ),
                    ),
                    const SizedBox(height: K.s4),
                    AnimatedTaka(
                      value: net.abs(),
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: 64,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: K.s8),
                    Text(
                      'You are owed ${taka(store.totalOwedToMe)} · You owe ${taka(store.totalIOwe)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ink.textMuted,
                      ),
                    ),
                    const SizedBox(height: K.s24),
                    Hairline(color: ink.accent, height: 2),
                    const SizedBox(height: K.s24),
                    Row(
                      children: [
                        Text(
                          'PEOPLE',
                          style: theme.textTheme.labelMedium?.copyWith(
                            letterSpacing: 2.5,
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(),
                        PressScale(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _showForm = !_showForm);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: ink.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SaluIcon(
                                  _showForm
                                      ? SaluIconKind.close
                                      : SaluIconKind.add,
                                  size: 16,
                                  color: ink.onPrimary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _showForm ? 'Close' : 'Add debt',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: ink.onPrimary,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_showForm) ...[
                      const SizedBox(height: K.s16),
                      _DebtForm(
                        person: _person,
                        amount: _amount,
                        note: _note,
                        direction: _direction,
                        onDirection: (d) => setState(() => _direction = d),
                        onSave: _addDebt,
                      ),
                    ],
                    const SizedBox(height: K.s16),
                  ]),
                ),
                if (people.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(K.s24, 0, K.s24, K.s24),
                    sliver: SliverList.list(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(K.r20),
                        child: Container(
                          color: ink.surface,
                          padding: const EdgeInsets.all(K.s24),
                          child: Column(
                            children: [
                              const ArtImage(
                                'assets/art/empty.svg',
                                height: 150,
                              ),
                              const SizedBox(height: K.s16),
                              Text(
                                'No open debts.',
                                style: theme.textTheme.headlineSmall,
                              ),
                              const SizedBox(height: K.s8),
                              Text(
                                'Lend someone money or borrow some —\nit will live here.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: ink.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ]),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(K.s24, 0, K.s24, K.s24),
                    sliver: SliverList.list(children: [
                      for (final entry in people.entries)
                        Padding(
                          padding: const EdgeInsets.only(bottom: K.s16),
                          child: _PersonCard(
                            person: entry.key,
                            debts: entry.value,
                            onSettle: () => _settle(entry.key, entry.value),
                            onDelete: (d) async {
                              await store.removeDebt(d.id);
                              _snack('Debt deleted',
                                  onUndo: () => store.addDebt(d));
                            },
                          ),
                        ),
                      if (settled.isNotEmpty) ...[
                        const SizedBox(height: K.s8),
                        Text(
                          'SETTLED',
                          style: theme.textTheme.labelMedium?.copyWith(
                            letterSpacing: 2.5,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: K.s12),
                        for (final d in settled)
                          Padding(
                            padding: const EdgeInsets.only(bottom: K.s8),
                            child: Row(
                              children: [
                                SaluIcon(SaluIconKind.checkCircle,
                                    size: 18, color: ink.accent),
                                const SizedBox(width: K.s8),
                                Expanded(
                                  child: Text(
                                    '${d.person} · ${taka(d.amount)}',
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(color: ink.textMuted),
                                  ),
                                ),
                                Text(
                                  dayLabel(d.date),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ]),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PersonCard extends StatelessWidget {
  final String person;
  final List<Debt> debts;
  final VoidCallback onSettle;
  final ValueChanged<Debt> onDelete;
  const _PersonCard({
    required this.person,
    required this.debts,
    required this.onSettle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final owedToMe = debts
        .where((d) => d.direction == DebtDirection.owedToMe)
        .fold<double>(0, (s, d) => s + d.amount);
    final iOwe = debts
        .where((d) => d.direction == DebtDirection.iOwe)
        .fold<double>(0, (s, d) => s + d.amount);
    final net = owedToMe - iOwe;
    return Container(
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(K.r20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  person,
                  style: theme.textTheme.displaySmall?.copyWith(fontSize: 32),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: K.s12),
              Text(
                taka(net.abs()),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: net >= 0 ? ink.primary : ink.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: K.s4),
          Text(
            net >= 0 ? 'owes you' : 'you owe',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: ink.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: K.s12),
          for (final d in debts)
            Padding(
              padding: const EdgeInsets.only(bottom: K.s8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${d.note.isEmpty ? 'Loan' : d.note} · ${dayLabel(d.date)}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    taka(d.amount),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(width: K.s8),
                  PressScale(
                    onTap: () => onDelete(d),
                    child: SaluIcon(SaluIconKind.delete,
                        size: 18, color: ink.danger),
                  ),
                ],
              ),
            ),
          const SizedBox(height: K.s8),
          Hairline(color: ink.accent, height: 1.5),
          const SizedBox(height: K.s12),
          PressScale(
            onTap: onSettle,
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: ink.primary,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SaluIcon(SaluIconKind.check, size: 18, color: ink.onPrimary),
                  const SizedBox(width: K.s8),
                  Text(
                    'Settle with $person',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: ink.onPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DebtForm extends StatelessWidget {
  final TextEditingController person;
  final TextEditingController amount;
  final TextEditingController note;
  final DebtDirection direction;
  final ValueChanged<DebtDirection> onDirection;
  final VoidCallback onSave;
  const _DebtForm({
    required this.person,
    required this.amount,
    required this.note,
    required this.direction,
    required this.onDirection,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(K.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Segmented<DebtDirection>(
            options: const [
              (DebtDirection.owedToMe, 'They owe me'),
              (DebtDirection.iOwe, 'I owe them'),
            ],
            selected: direction,
            onChanged: onDirection,
          ),
          const SizedBox(height: K.s24),
          Text('PERSON',
              style: theme.textTheme.labelMedium?.copyWith(
                letterSpacing: 2.5,
                fontSize: 11,
              )),
          const SizedBox(height: K.s8),
          TextField(
            controller: person,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Rahim'),
          ),
          const SizedBox(height: K.s20),
          Text('AMOUNT',
              style: theme.textTheme.labelMedium?.copyWith(
                letterSpacing: 2.5,
                fontSize: 11,
              )),
          const SizedBox(height: K.s8),
          TextField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(hintText: '500'),
          ),
          const SizedBox(height: K.s20),
          Text('NOTE',
              style: theme.textTheme.labelMedium?.copyWith(
                letterSpacing: 2.5,
                fontSize: 11,
              )),
          const SizedBox(height: K.s8),
          TextField(
            controller: note,
            decoration: const InputDecoration(hintText: 'Optional'),
          ),
          const SizedBox(height: K.s24),
          PressScale(
            onTap: onSave,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: ink.primary,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.center,
              child: Text(
                'Save debt',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: ink.onPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
