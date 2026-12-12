// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../services/groq.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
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
    'food':
        'Cook at home or eat mess food instead of restaurants — skipping one outside meal saves a lot each month. Tea at home costs half of a tea stall.',
    'transport':
        'Take the bus instead of rickshaws, and walk short distances. Save CNG/Uber for when you truly need it.',
    'mobile':
        'Look for recharge offers; bigger packs cost less per GB. Turn data off on Wi-Fi.',
    'hangout':
        'Split hangout costs and set a fixed monthly hangout limit — when it ends, wait for next month.',
    'gaming':
        'One in-game purchase a month, amount fixed in advance. Try free events and rewards first.',
    'groceries':
        'Shop with a list and buy nothing outside it. One weekly grocery run costs less than daily trips.',
    'shopping':
        'Wait 24 hours before buying — if you do not need it, the urge passes. Wait for sales.',
    'health':
        'Generic medicine costs less — ask your doctor. Regular checkups prevent big bills.',
    'study':
        'Get books from the library or second-hand; read PDFs on your phone instead of printing.',
    'home':
        'Keep home costs clearly split with roommates and cut electricity/water waste.',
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
      final top = byCat.first;
      final label = store.categoryById(top.key).label;
      final pct = spent > 0 ? (top.value / spent * 100).round() : 0;
      out.add(_Suggestion(
        Icons.trending_up,
        'Biggest spending: $label',
        'This month $label took ${taka(top.value)} — $pct% of all spending. '
            'Cutting 20% here saves ${taka(top.value * 0.2)} a month.',
        taka(top.value),
      ));
      for (final e in byCat.take(3)) {
        final l = store.categoryById(e.key).label;
        final cut = e.value * 0.2;
        out.add(_Suggestion(
          Icons.content_cut,
          'Cut $l: save ${taka(cut)}',
          '${_alternatives[e.key] ?? 'This category takes ${taka(e.value)} a month. Target a 20% cut — keep it within ${taka(e.value - cut)}.'}',
          '-${taka(cut)}',
          e.key,
          e.value - cut,
        ));
      }
    }

    if (budget > 0) {
      final left = budget - store.monthTotal;
      out.add(_Suggestion(
        Icons.calendar_month_outlined,
        'How much to spend per day',
        left > 0
            ? '${taka(left)} of budget left, $daysLeft days to go. Stay within ${taka(left / daysLeft)} a day and the budget holds. Weekly limit ${taka(left / daysLeft * 7)}.'
            : 'Budget is over by ${taka(-left)}. For the next $daysLeft days spend only on essentials, or next month gets tight.',
        left > 0 ? '${taka(left / daysLeft)}/day' : taka(left),
      ));
    } else {
      out.add(_Suggestion(
        Icons.flag_outlined,
        'Set a monthly budget first',
        'Without a budget you cannot tell if spending is too high. '
            'You have spent ${taka(spent)} so far this month — start with a budget around ${taka(spent / now.day * daysInMonth)}.',
      ));
    }

    if (income > 0) {
      final save = income * 0.2;
      out.add(_Suggestion(
        Icons.savings_outlined,
        'Saving plan: 20% of income',
        'Income this month is ${taka(income)}. Move ${taka(save)} to a separate wallet/bank first, then live on the rest. '
            'In 6 months that becomes ${taka(save * 6)}.',
        taka(save),
      ));
    } else {
      out.add(const _Suggestion(
        Icons.savings_outlined,
        'Add income to build a saving plan',
        'Type salary or other income in the AI bar — "salary 20000 pelam" — '
            'then I can work out how much you can save.',
      ));
    }

    final recurring = store.recurring;
    if (recurring.isNotEmpty) {
      final r = recurring.first;
      out.add(_Suggestion(
        Icons.repeat,
        'Repeating: ${r.note}',
        '${r.note} happened ${r.count} times, about ${taka(r.typical)} each. '
            'Cutting or stopping it saves about ${taka(r.typical * 4)} a month.',
      ));
    }

    final biggest = store.biggestThisMonth;
    if (biggest != null && biggest.amount > spent * 0.25) {
      out.add(_Suggestion(
        Icons.warning_amber_outlined,
        'One big expense: ${biggest.note}',
        '${biggest.note} cost ${taka(biggest.amount)} — a big share of the month. '
            'Plan big purchases ahead and save separately instead of buying suddenly.',
        taka(biggest.amount),
      ));
    }

    out.add(_Suggestion(
      Icons.lightbulb_outline,
      'How to spend — a simple rule',
      '50% needs (home, food, transport), 30% wants (hangouts, gaming, shopping), '
          '20% saving. Log spending in the AI bar daily — tracking alone reduces spending.',
    ));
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
      'You are a practical money coach for a Bangladeshi student. '
          'Reply ONLY JSON {"suggestions": "text"} with concrete suggestions '
          'in simple English only: where spending is high, '
          'what to cut and by how many taka, daily/weekly limits, cheaper '
          'alternatives per category, and a saving plan. Short paragraphs, '
          'specific taka amounts, no generic lecture.',
      'This month spent ${store.monthSpent.round()} BDT, income '
          '${store.monthIncome.round()} BDT, budget ${store.monthlyBudget.round()} BDT. '
          'Categories: $byCat. Today spent ${store.todayTotal.round()} BDT.',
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
          appBar: AppBar(
            title: Row(
              children: [
                const Text('AI Suggestions'),
                const SizedBox(width: DTSpacing.sm),
                NewBadge('suggestions-title'),
              ],
            ),
          ),
          body: !hasData
              ? EmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Add some expenses first',
                  body:
                      'Once you add expenses, this page shows where money goes, '
                      'what to cut, and how much to spend daily — A to Z.',
                )
              : ListView(
                  padding:
                      const EdgeInsets.fromLTRB(K.margin, K.s8, K.margin, 40),
                  children: [
                    FadeUp(
                      child: Container(
                        padding: const EdgeInsets.all(K.s20),
                        decoration: BoxDecoration(
                          color: ink.forest,
                          borderRadius: BorderRadius.circular(K.r24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AiMark(size: 26, color: ink.lime),
                                const SizedBox(width: DTSpacing.sm),
                                Text('This month at a glance',
                                    style: theme.textTheme.titleLarge
                                        ?.copyWith(color: ink.onForest)),
                                const SizedBox(width: DTSpacing.sm),
                                NewBadge('suggestions-summary'),
                              ],
                            ),
                            const SizedBox(height: K.s12),
                            AnimatedTaka(
                              value: store.monthSpent,
                              style: theme.textTheme.displaySmall
                                  ?.copyWith(color: ink.onForest),
                            ),
                            Text(
                              'spent · income +${taka(store.monthIncome)}'
                              '${store.monthlyBudget > 0 ? ' · budget ${taka(store.monthlyBudget)}' : ''}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                  color: ink.onForest.withValues(alpha: 0.78)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: K.s16),
                    if (store.groqApiKey.trim().isNotEmpty)
                      FadeUp(
                        index: 1,
                        child: PressScale(
                          onTap: _busy ? null : _askAi,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            decoration: BoxDecoration(
                              color: ink.lime,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                            ),
                            alignment: Alignment.center,
                            child: _busy
                                ? const ThinkingDots()
                                : Text('Ask the AI',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: ink.onLime)),
                          ),
                        ),
                      ),
                    if (_aiText != null) ...[
                      const SizedBox(height: K.s16),
                      FadeUp(
                        child: Container(
                          padding: const EdgeInsets.all(K.s20),
                          decoration: BoxDecoration(
                            color: ink.limeSoft,
                            borderRadius: BorderRadius.circular(K.r24),
                          ),
                          child:
                              Text(_aiText!, style: theme.textTheme.bodyMedium),
                        ),
                      ),
                    ],
                    if (_aiError != null) ...[
                      const SizedBox(height: K.s12),
                      Text('AI is not responding — local analysis below.',
                          style: theme.textTheme.bodySmall),
                    ],
                    const SectionHeader('Suggestions',
                        isNew: true, newId: 'suggestions-list'),
                    for (var i = 0; i < suggestions.length; i++)
                      ScaleIn(
                        index: i > 5 ? 5 : i,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: K.s12),
                          padding: const EdgeInsets.all(K.s16),
                          decoration: BoxDecoration(
                            color: ink.surface,
                            borderRadius: BorderRadius.circular(K.r24),
                            boxShadow: DTElevation.card,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: ink.limeSoft,
                                  borderRadius:
                                      BorderRadius.circular(DTRadius.sm),
                                ),
                                child: AppIcon(suggestions[i].icon,
                                    size: 22, color: ink.forest),
                              ),
                              const SizedBox(width: K.s12),
                              Expanded(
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
                          ),
                        ),
                      ),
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
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Limit set: ${taka(widget.limit)}')));
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(
            horizontal: DTSpacing.md, vertical: DTSpacing.sm),
        decoration: BoxDecoration(
          color: _applied ? ink.success : ink.lime,
          borderRadius: BorderRadius.circular(DTRadius.pill),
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
            _applied ? 'Limit set \u2713' : 'Apply as limit',
            key: ValueKey(_applied),
            style: theme.textTheme.labelMedium?.copyWith(color: ink.onLime),
          ),
        ),
      ),
    );
  }
}
