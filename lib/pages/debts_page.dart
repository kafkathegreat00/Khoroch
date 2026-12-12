// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import '../services/l10n.dart';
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
    showBakshoToast(context, message, onUndo: onUndo);
  }

  Future<void> _addDebt() async {
    final person = _person.text.trim();
    final amount = double.tryParse(_amount.text.replaceAll(',', '')) ?? 0;
    if (person.isEmpty || amount <= 0) {
      _snack('Name and amount are both required.'.tr);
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
        ? '$person owes you ${taka(amount)}'.tr
        : 'You owe $person ${taka(amount)}'.tr);
  }

  /// Partial OR full settle, both directions (v10.3.1, Salman):
  /// "kew taka paile settle ashe kn sudhu, olpo olpo takao dite
  /// pari" — amount field up front, quick amounts, remaining
  /// shown live. Works when they owe him and when he owes them.
  Future<void> _settlePerson(String person, List<Debt> debts,
      {bool partial = false}) async {
    final ink = InkTone.of(context);
    final total = debts.fold<double>(0, (s, d) => s + d.amount);
    final owedToMe = debts.first.direction == DebtDirection.owedToMe;
    final amountCtl =
        TextEditingController(text: partial ? '' : '${total.round()}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) {
          final pay = double.tryParse(amountCtl.text.replaceAll(',', '')) ?? 0;
          final valid = pay > 0 && pay <= total;
          final remaining = total - (valid ? pay : 0);
          return AlertDialog(
            title:
                Text(owedToMe ? 'Receive from $person'.tr : 'Pay $person'.tr),
            content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(owedToMe
                      ? '$person owes you ${taka(total)}. Enter how much you received — full or a part:'
                          .tr
                      : 'You owe $person ${taka(total)}. Enter how much you paid — full or a part:'
                          .tr),
                  const SizedBox(height: DTSpacing.md),
                  TextField(
                      key: const ValueKey('partial-settle-amount'),
                      controller: amountCtl,
                      autofocus: true,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setLocal(() {}),
                      decoration: InputDecoration(
                          labelText:
                              owedToMe ? 'Received (৳)'.tr : 'Paid (৳)'.tr,
                          hintText: L10n.digits('e.g. 200'))),
                  const SizedBox(height: DTSpacing.md),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final v in [100, 200, 500])
                        if (v < total)
                          PressScale(
                            onTap: () => setLocal(() => amountCtl.text = '$v'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 9),
                              decoration: BoxDecoration(
                                color: ink.surface2,
                                borderRadius: DTShape.chip,
                              ),
                              child: Text(taka(v.toDouble())),
                            ),
                          ),
                      PressScale(
                        onTap: () =>
                            setLocal(() => amountCtl.text = '${total.round()}'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            color: ink.surface2,
                            borderRadius: DTShape.chip,
                          ),
                          child: Text('Full amount'.tr),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.md),
                  AnimatedSwitcher(
                    duration: K.fast,
                    child: Text(
                      !valid
                          ? 'Enter an amount up to ${taka(total)}.'.tr
                          : remaining > 0
                              ? 'Remaining after this: ${taka(remaining)}'.tr
                              : 'This settles it fully.'.tr,
                      key: ValueKey('$valid-${remaining.round()}'),
                      style: TextStyle(color: ink.textMuted),
                    ),
                  ),
                ]),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child:
                    Text('Cancel'.tr, style: TextStyle(color: ink.textMuted)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ink.primary,
                  foregroundColor: ink.onPrimary,
                  shape: const RoundedRectangleBorder(
                      borderRadius: DTShape.button),
                ),
                onPressed: valid ? () => Navigator.of(context).pop(true) : null,
                child: Text(owedToMe ? 'Receive'.tr : 'Pay'.tr),
              ),
            ],
          );
        },
      ),
    );
    if (ok != true) return;
    final pay = double.tryParse(amountCtl.text.replaceAll(',', '')) ?? total;
    final snapshot = {for (final d in store.debts) d.id: d};
    final beforeIds = store.debts.map((d) => d.id).toSet();
    double applied;
    if (pay < total && pay > 0) {
      applied = await store.settlePartial(person, pay,
          direction: debts.first.direction);
    } else {
      // Full settle only this direction's entries.
      applied = total;
      for (final d in debts) {
        await store
            .updateDebt(d.copyWith(settled: true, settledAt: DateTime.now()));
      }
    }
    HapticFeedback.mediumImpact();
    final remaining = total - applied;
    _snack(
        remaining > 0
            ? '${owedToMe ? 'Received' : 'Paid'} ${taka(applied)} · ${taka(remaining)} left with $person'
                .tr
            : 'Settled with $person'.tr, onUndo: () async {
      for (final d
          in store.debts.where((d) => !beforeIds.contains(d.id)).toList()) {
        await store.removeDebt(d.id);
      }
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
            title: Text('Debts'.tr),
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
            padding: const EdgeInsets.only(bottom: DTSpacing.floatingClearance),
            children: [
              FadeUp(
                child: Container(
                  margin:
                      const EdgeInsets.fromLTRB(K.margin, K.s8, K.margin, 0),
                  padding: const EdgeInsets.all(K.s24),
                  decoration: BoxDecoration(
                    color: ink.forest,
                    borderRadius:
                        BorderRadius.circular(DTRadius.xl + DTSpacing.xs),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: ink.lime,
                          borderRadius: DTShape.badge,
                        ),
                        child: Text(
                          net >= 0
                              ? 'PEOPLE OWE YOU, NET'.tr
                              : 'YOU OWE, NET'.tr,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: ink.onLime,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: K.s16),
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 2),
                        child: AnimatedTaka(
                          value: net.abs(),
                          style: theme.textTheme.displayLarge
                              ?.copyWith(color: ink.onForest),
                        ),
                      ),
                      const SizedBox(height: K.s16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Owed to you'.tr,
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
                                Text('You owe'.tr,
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
                        decoration: BoxDecoration(
                          color: ink.surface,
                          borderRadius: BorderRadius.circular(DTRadius.xl),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Add a debt'.tr,
                                style: theme.textTheme.titleLarge),
                            const SizedBox(height: DTSpacing.xl),
                            Segmented<DebtDirection>(
                              options: [
                                (
                                  value: DebtDirection.owedToMe,
                                  label: 'They owe me'.tr
                                ),
                                (
                                  value: DebtDirection.iOwe,
                                  label: 'I owe them'.tr
                                ),
                              ],
                              selected: _direction,
                              onChanged: (d) => setState(() => _direction = d),
                            ),
                            const SizedBox(height: DTSpacing.xl),
                            Text('Person'.tr,
                                style: theme.textTheme.labelLarge),
                            const SizedBox(height: DTSpacing.sm),
                            TextField(
                              controller: _person,
                              textCapitalization: TextCapitalization.words,
                              decoration:
                                  InputDecoration(hintText: 'e.g. Rahim'.tr),
                            ),
                            const SizedBox(height: DTSpacing.xl),
                            Text('Amount'.tr,
                                style: theme.textTheme.labelLarge),
                            const SizedBox(height: DTSpacing.sm),
                            TextField(
                              controller: _amount,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: InputDecoration(
                                  prefixText: '৳ ', hintText: '0'),
                            ),
                            const SizedBox(height: DTSpacing.xl),
                            Text('Note (optional)'.tr,
                                style: theme.textTheme.labelLarge),
                            const SizedBox(height: DTSpacing.sm),
                            TextField(
                              controller: _note,
                              decoration: InputDecoration(
                                  hintText: 'e.g. Lunch money'.tr),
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
                                  borderRadius: DTShape.button,
                                ),
                                alignment: Alignment.center,
                                child: Text('Add debt'.tr,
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
                    title: 'No open debts'.tr,
                    body:
                        'Type "Rahim 500 taka dhar nilo" on Home, or add one here.'
                            .tr,
                    actionLabel: 'Add a debt'.tr,
                    onAction: () => setState(() => _showForm = true),
                  ),
                )
              else ...[
                SectionHeader('Open debts'.tr),
                for (var i = 0; i < groups.entries.length; i++)
                  FadeUp(
                    index: i + 1,
                    child: _personCard(groups.entries.elementAt(i).value),
                  ),
              ],
              if (settled.isNotEmpty) ...[
                SectionHeader('Settled'.tr),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: K.margin),
                  padding: const EdgeInsets.symmetric(
                      horizontal: K.s16, vertical: K.s8),
                  decoration: BoxDecoration(
                    color: ink.surface,
                    borderRadius: BorderRadius.circular(DTRadius.xl),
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
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(DTRadius.xl),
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
                  borderRadius: DTShape.iconTile,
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
                      owedToMe ? 'owes you'.tr : 'you owe'.tr,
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
                      '${d.note.isEmpty ? 'Debt'.tr : d.note} · ${dayLabel(d.date)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Text(taka(d.amount), style: theme.textTheme.bodyMedium),
                  const SizedBox(width: K.s8),
                  PressScale(
                    onTap: () async {
                      await store.removeDebt(d.id);
                      _snack('Removed'.tr, onUndo: () => store.addDebt(d));
                    },
                    child: AppIcon(Icons.delete_outline,
                        size: 19, color: ink.textMuted),
                  ),
                ],
              ),
            ),
          const SizedBox(height: K.s12),
          Row(
            children: [
              Expanded(
                child: PressScale(
                  key: ValueKey(
                      'partial-settle-${first.person}-${first.direction.name}'),
                  onTap: () =>
                      _settlePerson(first.person, debts, partial: true),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
                    decoration: BoxDecoration(
                      color: ink.surface2,
                      borderRadius: DTShape.button,
                    ),
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(owedToMe ? 'Receive part'.tr : 'Pay part'.tr,
                          maxLines: 1,
                          softWrap: false,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(color: ink.text)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: K.s12),
              Expanded(
                child: PressScale(
                  key: ValueKey(
                      'settle-all-${first.person}-${first.direction.name}'),
                  onTap: () => _settlePerson(first.person, debts),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
                    decoration: BoxDecoration(
                      color: ink.forest,
                      borderRadius: DTShape.button,
                    ),
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Settle ${taka(total)}'.tr,
                          maxLines: 1,
                          softWrap: false,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(color: ink.onForest)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
