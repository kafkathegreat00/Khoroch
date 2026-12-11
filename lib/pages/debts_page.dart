// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/motion.dart';

/// Debts — standard iOS list. One summary card, one labelled
/// "Add debt" button that opens a clear form, one person per card
/// with a labelled "Settle" button. No huge poster type, no art,
/// no hidden actions. Settle asks first, and can be undone.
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
          appBar: AppBar(
            title: const Text('Debts'),
            actions: [
              TextButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _showForm = !_showForm);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      _showForm ? CupertinoIcons.xmark : CupertinoIcons.plus,
                      size: 18,
                      color: ink.primary,
                    ),
                    const SizedBox(width: 2),
                    Text(_showForm ? 'Close' : 'Add debt',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: ink.primary,
                          fontSize: 17,
                        )),
                  ],
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: K.s24),
            children: [
              SpringFadeIn(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        net >= 0 ? 'Coming back' : 'Going out',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: ink.textMuted,
                        ),
                      ),
                      const SizedBox(height: K.s4),
                      AnimatedTaka(
                        value: net.abs(),
                        style: theme.textTheme.displayLarge,
                      ),
                      const SizedBox(height: K.s4),
                      Text(
                        'You are owed ${taka(store.totalOwedToMe)} · You owe ${taka(store.totalIOwe)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              if (_showForm) ...[
                const SectionLabel('New debt'),
                SpringFadeIn(
                  key: const ValueKey('debt-form'),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: K.s16),
                    padding: const EdgeInsets.all(K.s16),
                    decoration: BoxDecoration(
                      color: ink.surface,
                      borderRadius: BorderRadius.circular(K.r16),
                    ),
                    child: _DebtForm(
                      person: _person,
                      amount: _amount,
                      note: _note,
                      direction: _direction,
                      onDirection: (d) => setState(() => _direction = d),
                      onSave: _addDebt,
                      onCancel: () => setState(() => _showForm = false),
                    ),
                  ),
                ),
              ],
              const SectionLabel('People'),
              if (people.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: K.s16),
                  child: Container(
                    padding: const EdgeInsets.all(K.s24),
                    decoration: BoxDecoration(
                      color: ink.surface,
                      borderRadius: BorderRadius.circular(K.r16),
                    ),
                    child: Column(
                      children: [
                        AppIcon(CupertinoIcons.person_2,
                            size: 36, color: ink.textMuted),
                        const SizedBox(height: K.s16),
                        Text('No open debts',
                            style: theme.textTheme.headlineSmall),
                        const SizedBox(height: K.s8),
                        Text(
                          'Tap Add debt to lend or borrow.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: ink.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (var i = 0; i < people.entries.length; i++)
                  SpringFadeIn(
                    key: ValueKey('person-${people.entries.elementAt(i).key}'),
                    delay: Duration(milliseconds: (i * 50).clamp(0, 250)),
                    child: Padding(
                      padding: const EdgeInsets.only(
                          left: K.s16, right: K.s16, bottom: K.s12),
                      child: _PersonCard(
                        person: people.entries.elementAt(i).key,
                        debts: people.entries.elementAt(i).value,
                        onSettle: () => _settle(people.entries.elementAt(i).key,
                            people.entries.elementAt(i).value),
                        onDelete: (d) async {
                          await store.removeDebt(d.id);
                          _snack('Debt deleted',
                              onUndo: () => store.addDebt(d));
                        },
                      ),
                    ),
                  ),
              if (settled.isNotEmpty) ...[
                const SectionLabel('Settled'),
                GroupCard(
                  children: [
                    for (final d in settled)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: K.s16, vertical: 12),
                        child: Row(
                          children: [
                            AppIcon(CupertinoIcons.checkmark_circle,
                                size: 20, color: ink.textMuted),
                            const SizedBox(width: K.s12),
                            Expanded(
                              child: Text(
                                '${d.person} · ${taka(d.amount)}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: ink.textMuted,
                                ),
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
                ),
              ],
            ],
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
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(K.r16),
      ),
      padding: const EdgeInsets.all(K.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: ink.lime,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  person.isNotEmpty ? person[0].toUpperCase() : '?',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: ink.onLime,
                  ),
                ),
              ),
              const SizedBox(width: K.s12),
              Expanded(
                child: Text(
                  person,
                  style: theme.textTheme.headlineSmall,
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
            style: theme.textTheme.bodySmall,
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
                  const SizedBox(width: K.s12),
                  PressScale(
                    onTap: () => onDelete(d),
                    child: AppIcon(CupertinoIcons.trash,
                        size: 18, color: ink.danger),
                  ),
                ],
              ),
            ),
          const SizedBox(height: K.s8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ink.primary,
                foregroundColor: ink.onPrimary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: onSettle,
              child: Text('Settle with $person'),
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
  final VoidCallback onCancel;
  const _DebtForm({
    required this.person,
    required this.amount,
    required this.note,
    required this.direction,
    required this.onDirection,
    required this.onSave,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Segmented<DebtDirection>(
            options: const [
              (DebtDirection.owedToMe, 'They owe me'),
              (DebtDirection.iOwe, 'I owe them'),
            ],
            selected: direction,
            onChanged: onDirection,
          ),
        ),
        const SizedBox(height: K.s24),
        Text('PERSON',
            style: theme.textTheme.labelMedium?.copyWith(
              letterSpacing: 2,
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
              letterSpacing: 2,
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
              letterSpacing: 2,
              fontSize: 11,
            )),
        const SizedBox(height: K.s8),
        TextField(
          controller: note,
          decoration: const InputDecoration(hintText: 'Optional'),
        ),
        const SizedBox(height: K.s24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999)),
                ),
                onPressed: onCancel,
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: K.s12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ink.primary,
                  foregroundColor: ink.onPrimary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999)),
                ),
                onPressed: onSave,
                child: const Text('Save debt'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
