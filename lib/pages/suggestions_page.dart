// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import '../services/l10n.dart';

import '../models/expense.dart';
import '../services/groq.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';

/// AI Suggestions (Salman, 2026-12-12): where spending is high,
/// what to cut and by how much, daily/weekly limits, cheaper
/// alternatives, saving plan — A to Z from his real data.
/// Groq when a key is present, smart local analysis otherwise.
class SuggestionsPage extends StatefulWidget {
  final Store store;
  const SuggestionsPage({super.key, required this.store});
  @override
  State<SuggestionsPage> createState() => _SuggestionsPageState();
}

class _Suggestion {
  final IconData icon;
  final String title;
  final String body;
  final String? amount;
  final String? categoryId;
  final double? limitValue;
  const _Suggestion(this.icon, this.title, this.body,
      [this.amount, this.categoryId, this.limitValue]);
}

class _SuggestionsPageState extends State<SuggestionsPage> {
  bool _busy = false;
  String? _aiText;
  String? _aiError;
  Store get store => widget.store;

  static const _alternatives = <String, String>{
    'food': 'Cook at home or mess food; skip one outside meal.',
    'transport': 'Bus over rickshaw; walk short trips.',
    'mobile': 'Bigger recharge pack, data off on Wi-Fi.',
    'hangout': 'Split costs; fixed monthly hangout limit.',
    'gaming': 'One fixed purchase a month; free events first.',
    'groceries': 'List first, one weekly run.',
    'shopping': 'Wait 24 hours before buying.',
    'health': 'Ask for generic medicine.',
    'study': 'Library / second-hand / PDF over print.',
    'home': 'Split home costs clearly with roommates.',
  };

  List<_Suggestion> _local() {
    final out = <_Suggestion>[];
    final byCat = store.monthByCategory;
    final spent = store.monthSpent;
    final income = store.monthIncome;
    final budget = store.monthlyBudget;
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = daysInMonth - now.day + 1;

    if (byCat.isNotEmpty) {
      // One useful cut only — the biggest category (v10.3.1
      // super minimal: no duplicate biggest + top-3 clutter).
      final top = byCat.first;
      final label = store.categoryById(top.key).label;
      final cut = top.value * 0.2;
      out.add(_Suggestion(
        Icons.content_cut,
        'Cut ${label.tr}'.tr,
        '${(_alternatives[top.key] ?? 'Keep it within ${taka(top.value - cut)}.').tr} ${'Saves ${taka(cut)}/month.'.tr}',
        '-${taka(cut)}',
        top.key,
        top.value - cut,
      ));
    }

    if (budget > 0) {
      final left = budget - store.monthTotal;
      out.add(_Suggestion(
        Icons.calendar_month_outlined,
        'Daily limit'.tr,
        left > 0
            ? '${taka(left)} left, $daysLeft days. Weekly limit ${taka(left / daysLeft * 7)}.'
                .tr
            : 'Over by ${taka(-left)}. Essentials only for $daysLeft days.'.tr,
        left > 0 ? '${taka(left / daysLeft)}/day'.tr : taka(left),
      ));
    } else {
      out.add(_Suggestion(
        Icons.flag_outlined,
        'Set a monthly budget first'.tr,
        'Spent ${taka(spent)} so far. Start around ${taka(spent / now.day * daysInMonth)}.'
            .tr,
      ));
    }

    if (income > 0) {
      final save = income * 0.2;
      out.add(_Suggestion(
        Icons.savings_outlined,
        'Save 20% of income'.tr,
        'Move ${taka(save)} aside first. Six months: ${taka(save * 6)}.'.tr,
        taka(save),
      ));
    }

    final recurring = store.recurring;
    if (recurring.isNotEmpty) {
      final r = recurring.first;
      out.add(_Suggestion(
        Icons.repeat,
        'Repeating: ${r.note}'.tr,
        '${r.count} times, about ${taka(r.typical)} each. Cutting it saves ${taka(r.typical * 4)}/month.'
            .tr,
      ));
    }

    final biggest = store.biggestThisMonth;
    if (biggest != null && biggest.amount > spent * 0.25) {
      out.add(_Suggestion(
        Icons.warning_amber_outlined,
        'One big expense: ${biggest.note}'.tr,
        '${taka(biggest.amount)} — plan big purchases ahead.'.tr,
        taka(biggest.amount),
      ));
    }

    return out;
  }

  Future<void> _askAi() async {
    setState(() {
      _busy = true;
      _aiError = null;
    });
    final byCat = store.monthByCategory
        .map(
            (e) => '${store.categoryById(e.key).label}: ${e.value.round()} BDT')
        .join(', ');
    final result = await GroqService(
      store.groqApiKey,
      preferredModel: store.groqModel.isEmpty ? null : store.groqModel,
      onModelUsed: (m) => store.setGroqModel(m),
    ).chatJson(
      L10n.bn
          ? 'You are a practical money coach for a Bangladeshi student. Reply ONLY JSON {"suggestions": "text"} with concrete suggestions in professional Bangla script (বাংলা) only, using Bangla digits (০-৯) for every number and taka amount: where spending is high, what to cut and by how many taka, daily limit, saving plan. Max 5 short lines, specific taka amounts, no English sentences, no generic lecture.'
          : 'You are a practical money coach for a Bangladeshi student. Reply ONLY JSON {"suggestions": "text"} with concrete suggestions in simple English only: where spending is high, what to cut and by how many taka, daily limit, saving plan. Max 5 short lines, specific taka amounts, no generic lecture.',
      'This month spent ${store.monthSpent.round()} BDT, income ${store.monthIncome.round()} BDT, budget ${store.monthlyBudget.round()} BDT. Categories: $byCat. Today spent ${store.todayTotal.round()} BDT.',
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _aiText = result.json?['suggestions']?.toString();
      _aiError = result.error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final hasData = store.expenses.isNotEmpty;
        final suggestions = hasData ? _local() : const <_Suggestion>[];
        return Scaffold(
          appBar: AppBar(title: Text('AI Suggestions'.tr)),
          body: !hasData
              ? EmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Add some expenses first'.tr,
                  body: 'Suggestions appear here from your real spending.'.tr,
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                      K.margin, K.s8, K.margin, DTSpacing.floatingClearance),
                  children: [
                    // Super minimal (v10.3.1): one clean list,
                    // no hero card, no badges, no icon tiles,
                    // no section clutter. Title + amount + one
                    // short line each.
                    FadeUp(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: K.s20, vertical: K.s8),
                        decoration: BoxDecoration(
                          color: ink.surface,
                          borderRadius: BorderRadius.circular(DTRadius.xl),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < suggestions.length; i++) ...[
                              if (i > 0) const SizedBox(height: DTSpacing.lg),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(suggestions[i].title,
                                              style:
                                                  theme.textTheme.titleMedium),
                                        ),
                                        if (suggestions[i].amount != null)
                                          Text(suggestions[i].amount!,
                                              style: theme.textTheme.labelLarge
                                                  ?.copyWith(
                                                      color: ink.success,
                                                      fontFeatures: K.tnum),
                                              maxLines: 1,
                                              softWrap: false),
                                      ],
                                    ),
                                    const SizedBox(height: DTSpacing.xs),
                                    Text(suggestions[i].body,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(color: ink.textMuted)),
                                    if (suggestions[i].categoryId != null)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            top: DTSpacing.sm),
                                        child: _ApplyLimitChip(
                                          store: store,
                                          categoryId:
                                              suggestions[i].categoryId!,
                                          limit: suggestions[i].limitValue ?? 0,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (store.groqApiKey.trim().isNotEmpty) ...[
                      const SizedBox(height: K.s16),
                      FadeUp(
                        index: 1,
                        child: PressScale(
                          onTap: _busy ? null : _askAi,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: ink.surface2,
                              borderRadius: DTShape.button,
                            ),
                            alignment: Alignment.center,
                            child: _busy
                                ? const ThinkingDots()
                                : Text('Ask the AI'.tr,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: ink.text)),
                          ),
                        ),
                      ),
                    ],
                    if (_aiText != null) ...[
                      const SizedBox(height: K.s16),
                      FadeUp(
                        child: Text(L10n.digits(_aiText!),
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: ink.textMuted)),
                      ),
                    ],
                    if (_aiError != null) ...[
                      const SizedBox(height: K.s12),
                      Text('AI is not responding right now.'.tr,
                          style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
        );
      },
    );
  }
}

/// Apply-as-limit label chip (v10.2): smooth spongy press,
/// colour morphs orange -> olive with a check once applied,
/// no jumpy rebuild animation.
class _ApplyLimitChip extends StatefulWidget {
  final Store store;
  final String categoryId;
  final double limit;
  const _ApplyLimitChip(
      {required this.store, required this.categoryId, required this.limit});
  @override
  State<_ApplyLimitChip> createState() => _ApplyLimitChipState();
}

class _ApplyLimitChipState extends State<_ApplyLimitChip> {
  bool _applied = false;
  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      onTap: _applied
          ? null
          : () async {
              tapHaptic();
              await widget.store
                  .setCategoryLimit(widget.categoryId, widget.limit);
              if (!mounted) return;
              setState(() => _applied = true);
              showBakshoToast(context, 'Limit set: ${taka(widget.limit)}');
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(
            horizontal: DTSpacing.md, vertical: DTSpacing.sm),
        decoration: BoxDecoration(
          color: _applied ? ink.success : ink.lime,
          borderRadius: DTShape.button,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween(begin: 0.92, end: 1.0).animate(animation),
              child: child,
            ),
          ),
          child: Text(
            _applied ? 'Limit set \u2713' : 'Apply as limit'.tr,
            key: ValueKey(_applied),
            style: theme.textTheme.labelMedium?.copyWith(color: ink.onLime),
          ),
        ),
      ),
    );
  }
}
