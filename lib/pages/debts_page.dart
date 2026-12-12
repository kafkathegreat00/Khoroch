// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';

/// Debts — net verdict first, then people. Who owes whom,
/// settle with confirm + undo.
class DebtsPage extends StatefulWidget {
  final Store store;
  const DebtsPage({super.key, required this.store});

  @override
  State<DebtsPage> createState() => _DebtsPageState();
}

class _DebtsPageState extends State<DebtsPage> {
  bool _showForm = false;
  final _person = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DebtDirection _direction = DebtDirection.owedToMe;
  DateTime _date = DateTime.now();

  Store get store => widget.store;

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _snack(String message, {VoidCallback? onUndo}) {
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 6),
      action: onUndo == null
          ? null
          : SnackBarAction(label: 'Undo', onPressed: onUndo),
    ));
  }

  Future<void> _addDebt() async {
    final person = _person.text.trim();
    final amount = double.tryParse(_amount.text.replaceAll(',', '')) ?? 0;
    if (person.isEmpty || amount <= 0) {
      _snack('Name and amount are both required.');
      return;
    }
    final now = DateTime.now();
    await store.addDebt(Debt(
      id: 'd${now.microsecondsSinceEpoch}',
      person: person,
      amount: amount,
      direction: _direction,
      note: _note.text.trim(),
      date: _date,
      createdAt: now,
    ));
    HapticFeedback.mediumImpact();
    _person.clear();
    _amount.clear();
    _note.clear();
    setState(() => _showForm = false);
    _snack(_direction == DebtDirection.owedToMe
        ? '$person owes you ${taka(amount)}'
        : 'You owe $person ${taka(amount)}');
  }

  Future<void> _settlePerson(String person, List<Debt> debts) async {
    final ink = InkTone.of(context);
    final total = debts.fold<double>(0, (s, d) => s + d.amount);
    final amountCtl = TextEditingController(text: '${total.round()}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Settle with $person?'),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${taka(total)} across ${debts.length} ${debts.length == 1 ? 'entry' : 'entries'}. Full or partial — edit amount:'),
              const SizedBox(height: DTSpacing.sm),
              TextField(
                  controller: amountCtl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Settle amount (৳)')),
            ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel', style: TextStyle(color: ink.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ink.primary,
              foregroundColor: ink.onPrimary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(DTRadius.pill)),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Settle'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final pay = double.tryParse(amountCtl.text.replaceAll(',', '')) ?? total;
    final snapshot = {for (final d in debts) d.id: d};
    if (pay < total && pay > 0) {
      await store.settlePartial(person, pay);
    } else {
      await store.settleDebtsForPerson(person);
    }
    HapticFeedback.mediumImpact();
    _snack('Settled with $person', onUndo: () async {
      for (final d in snapshot.values) {
        await store.updateDebt(d);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final net = store.totalOwedToMe - store.totalIOwe;
        // Group unsettled by person+direction.
        final groups = <String, List<Debt>>{};
        for (final d in store.unsettledDebts) {
          groups
              .putIfAbsent('${d.person}|${d.direction.name}', () => [])
              .add(d);
        }
        final settled = store.debts.where((d) => d.settled).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Debts'),
            actions: [
              PressScale(
                onTap: () {
                  tapHaptic();
                  setState(() => _showForm = !_showForm);
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: K.margin),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: ink.forest,
                      shape: BoxShape.circle,
                    ),
                    child: AppIcon(_showForm ? Icons.close : Icons.add,
                        size: 22, color: ink.lime),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 96), // clear floating menu
            children: [
              FadeUp(
                child: Container(
                  margin:
                      const EdgeInsets.fromLTRB(K.margin, K.s8, K.margin, 0),
                  padding: const EdgeInsets.all(K.s24),
                  decoration: ShapeDecoration(
                    color: ink.forest,
                    shape: const AngledBoxShape(radius: 28, slant: 16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: ink.lime,
                          borderRadius: BorderRadius.circular(DTRadius.pill),
                        ),
                        child: Text(
                          net >= 0 ? 'PEOPLE OWE YOU, NET' : 'YOU OWE, NET',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: ink.onLime,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: K.s16),
                      AnimatedTaka(
                        value: net.abs(),
                        style: theme.textTheme.displayLarge
                            ?.copyWith(color: ink.onForest),
                      ),
                      const SizedBox(height: K.s16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Owed to you',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                            color: ink.onForest
                                                .withValues(alpha: 0.65))),
                                Text(taka(store.totalOwedToMe),
                                    style: theme.textTheme.titleLarge
                                        ?.copyWith(color: ink.onForest)),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('You owe',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                            color: ink.onForest
                                                .withValues(alpha: 0.65))),
                                Text(taka(store.totalIOwe),
                                    style: theme.textTheme.titleLarge
                                        ?.copyWith(color: ink.onForest)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: K.med,
                curve: K.spring,
                alignment: Alignment.topCenter,
                child: _showForm
                    ? Container(
                        margin: const EdgeInsets.fromLTRB(
                            K.margin, K.s16, K.margin, 0),
                        padding: const EdgeInsets.all(K.s20),
                        decoration: ShapeDecoration(
                          color: ink.surface,
                          shape: const AngledBoxShape(radius: 24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Add a debt',
                                style: theme.textTheme.titleLarge),
                            const SizedBox(height: DTSpacing.xl),
                            Segmented<DebtDirection>(
                              options: const [
                                (
                                  value: DebtDirection.owedToMe,
                                  label: 'They owe me'
                                ),
                                (
                                  value: DebtDirection.iOwe,
                                  label: 'I owe them'
                                ),
                              ],
                              selected: _direction,
                              onChanged: (d) => setState(() => _direction = d),
                            ),
                            const SizedBox(height: DTSpacing.xl),
                            Text('Person', style: theme.textTheme.labelLarge),
                            const SizedBox(height: DTSpacing.sm),
                            TextField(
                              controller: _person,
                              textCapitalization: TextCapitalization.words,
                              decoration:
                                  const InputDecoration(hintText: 'e.g. Rahim'),
                            ),
                            const SizedBox(height: DTSpacing.xl),
                            Text('Amount', style: theme.textTheme.labelLarge),
                            const SizedBox(height: DTSpacing.sm),
                            TextField(
                              controller: _amount,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  prefixText: '৳ ', hintText: '0'),
                            ),
                            const SizedBox(height: DTSpacing.xl),
                            Text('Note (optional)',
                                style: theme.textTheme.labelLarge),
                            const SizedBox(height: DTSpacing.sm),
                            TextField(
                              controller: _note,
                              decoration: const InputDecoration(
                                  hintText: 'e.g. Lunch money'),
                            ),
                            const SizedBox(height: DTSpacing.xl),
                            PressScale(
                              onTap: () async {
                                final now = DateTime.now();
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: _date,
                                  firstDate: DateTime(2020),
                                  lastDate: now.add(const Duration(days: 365)),
                                );
                                if (picked != null && mounted) {
                                  setState(() => _date = picked);
                                }
                              },
                              child: Row(
                                children: [
                                  AppIcon(Icons.calendar_month_outlined,
                                      color: ink.textMuted),
                                  const SizedBox(width: K.s8),
                                  Text(dayLabel(_date),
                                      style: theme.textTheme.titleMedium),
                                ],
                              ),
                            ),
                            const SizedBox(height: DTSpacing.xxl),
                            PressScale(
                              onTap: _addDebt,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    vertical: DTSpacing.lg),
                                decoration: BoxDecoration(
                                  color: ink.lime,
                                  borderRadius:
                                      BorderRadius.circular(DTRadius.pill),
                                ),
                                alignment: Alignment.center,
                                child: Text('Add debt',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: ink.onLime)),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              if (groups.isEmpty)
                FadeUp(
                  index: 1,
                  child: EmptyState(
                    icon: Icons.people_outline,
                    title: 'No open debts',
                    body:
                        'Type "Rahim 500 taka dhar nilo" on Home, or add one here.',
                    actionLabel: 'Add a debt',
                    onAction: () => setState(() => _showForm = true),
                  ),
                )
              else ...[
                const SectionHeader('Open'),
                for (var i = 0; i < groups.entries.length; i++)
                  FadeUp(
                    index: i + 1,
                    child: _personCard(groups.entries.elementAt(i).value),
                  ),
              ],
              if (settled.isNotEmpty) ...[
                const SectionHeader('Settled'),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: K.margin),
                  padding: const EdgeInsets.symmetric(
                      horizontal: K.s16, vertical: K.s8),
                  decoration: ShapeDecoration(
                    color: ink.surface,
                    shape: const AngledBoxShape(radius: 24),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < settled.length; i++) ...[
                        if (i > 0) SizedBox(height: DTSpacing.sm),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              AppIcon(Icons.check_circle_outline,
                                  size: DTIcon.md, color: ink.success),
                              const SizedBox(width: K.s12),
                              Expanded(
                                child: Text(
                                  '${settled[i].person} · ${dayLabel(settled[i].date)}',
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(color: ink.textMuted),
                                ),
                              ),
                              Text(taka(settled[i].amount),
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(color: ink.textMuted)),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _personCard(List<Debt> debts) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final first = debts.first;
    final total = debts.fold<double>(0, (s, d) => s + d.amount);
    final owedToMe = first.direction == DebtDirection.owedToMe;
    return Container(
      margin: const EdgeInsets.fromLTRB(K.margin, 0, K.margin, K.s12),
      padding: const EdgeInsets.all(K.s20),
      decoration: ShapeDecoration(
        color: ink.surface,
        shape: const AngledBoxShape(radius: 24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: ink.lime,
                  borderRadius: BorderRadius.circular(DTRadius.md),
                ),
                alignment: Alignment.center,
                child: Text(
                  first.person.isEmpty ? '?' : first.person[0].toUpperCase(),
                  style:
                      theme.textTheme.titleLarge?.copyWith(color: ink.onLime),
                ),
              ),
              const SizedBox(width: K.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(first.person, style: theme.textTheme.titleLarge),
                    Text(
                      owedToMe ? 'owes you' : 'you owe',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              MoneyText(total,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: owedToMe ? ink.success : ink.danger,
                  )),
            ],
          ),
          const SizedBox(height: K.s12),
          for (final d in debts)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${d.note.isEmpty ? 'Debt' : d.note} · ${dayLabel(d.date)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Text(taka(d.amount), style: theme.textTheme.bodyMedium),
                  const SizedBox(width: K.s8),
                  PressScale(
                    onTap: () async {
                      await store.removeDebt(d.id);
                      _snack('Removed', onUndo: () => store.addDebt(d));
                    },
                    child: AppIcon(Icons.delete_outline,
                        size: 19, color: ink.textMuted),
                  ),
                ],
              ),
            ),
          const SizedBox(height: K.s12),
          PressScale(
            onTap: () => _settlePerson(first.person, debts),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: ink.forest,
                borderRadius: BorderRadius.circular(DTRadius.pill),
              ),
              alignment: Alignment.center,
              child: Text('Settle ${taka(total)}',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(color: ink.onForest)),
            ),
          ),
        ],
      ),
    );
  }
}
