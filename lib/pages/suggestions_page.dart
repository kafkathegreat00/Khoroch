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
        'Hotel/restaurant er bodle bashar khabar ba mess er khabar — ek bela baire na khele mashe onek bache. Cha dokane na kheye bashay banale khoroch ordhek.',
    'transport':
        'Rickshaw er bodle bus ba hete jawa jay emon durotto hete jao. CNG/Uber shudhu dorkar hole, regular route e bus pass type ovvas koro.',
    'mobile':
        'Recharge offer dekhe nao, boro pack ekbare kinle per-GB sosta pore. Wi-Fi thakle data off rakho.',
    'hangout':
        'Adda te khoroch vag kore nao, mashe hangout er ekta fixed limit rakho — limit sesh hole next month.',
    'gaming':
        'In-game kena mashe ekbar, age theke amount fixed. Free event/reward diye age try koro.',
    'groceries':
        'Bazar list kore jao, list er baire kena bondho. Paka bazar theke saptahik bazar ekbare korle dam kom pore.',
    'shopping':
        'Kinar age 24 ghonta wait koro — dorkar na hole iccha ta chole jay. Sale er jonno wait koro.',
    'health':
        'Generic osudh e dam kom, doctor ke jiggesh kore nao. Regular checkup e boro khoroch bache.',
    'study':
        'Boi library/second-hand theke nao, PDF thakle print na kore phone e poro.',
    'home':
        'Bashar khoroch roommate der sathe vag clear rakho, bijli/pani opochoy komao.',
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
        'Sobcheye beshi khoroch: $label',
        'Ei mashe $label e ${taka(top.value)} geche — total khoroch er $pct%. '
            'Ekhane 20% komale mashe ${taka(top.value * 0.2)} bachbe.',
        taka(top.value),
      ));
      for (final e in byCat.take(3)) {
        final l = store.categoryById(e.key).label;
        final cut = e.value * 0.2;
        out.add(_Suggestion(
          Icons.content_cut,
          '$l komao: ${taka(cut)} bachao',
          '${_alternatives[e.key] ?? 'Ei category te mashe ${taka(e.value)} jacche. 20% komanor target nao — ${taka(e.value - cut)} er moddhe rakho.'}',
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
        'Protidin kototuku khoroch korba',
        left > 0
            ? 'Budget er ${taka(left)} baki, $daysLeft din baki. Protidin ${taka(left / daysLeft)} er moddhe thakle budget thik thakbe. Saptahik limit ${taka(left / daysLeft * 7)}.'
            : 'Budget sesh, ${taka(-left)} beshi khoroch hoye geche. Baki $daysLeft din shudhu dorkari khoroch koro, nahole next month e chap porbe.',
        left > 0 ? '${taka(left / daysLeft)}/day' : taka(left),
      ));
    } else {
      out.add(_Suggestion(
        Icons.flag_outlined,
        'Age ekta monthly budget set koro',
        'Budget na thakle bujha jay na khoroch beshi hocche kina. '
            'Ei mashe ekhn porjonto ${taka(spent)} khoroch — er upor vitti kore ${taka(spent / now.day * daysInMonth)} er ekta budget diye shuru koro.',
      ));
    }

    if (income > 0) {
      final save = income * 0.2;
      out.add(_Suggestion(
        Icons.savings_outlined,
        'Saving plan: income er 20%',
        'Ei mashe income ${taka(income)}. Agei ${taka(save)} alada wallet/bank e soriye rakho, baki taka diye mas chalao. '
            'Evabe 6 mashe ${taka(save * 6)} jombe.',
        taka(save),
      ));
    } else {
      out.add(const _Suggestion(
        Icons.savings_outlined,
        'Income add koro, saving plan banai',
        'Salary ba onno income AI bar e likho — "salary 20000 pelam" — '
            'tahole koto bachano jay seta hisab kore dibo.',
      ));
    }

    final recurring = store.recurring;
    if (recurring.isNotEmpty) {
      final r = recurring.first;
      out.add(_Suggestion(
        Icons.repeat,
        'Bar bar hocche: ${r.note}',
        '${r.note} ${r.count} bar hoyeche, protibar pray ${taka(r.typical)}. '
            'Eta komale ba bondho korle mashe pray ${taka(r.typical * 4)} bachbe.',
      ));
    }

    final biggest = store.biggestThisMonth;
    if (biggest != null && biggest.amount > spent * 0.25) {
      out.add(_Suggestion(
        Icons.warning_amber_outlined,
        'Ekta boro khoroch: ${biggest.note}',
        '${biggest.note} e ${taka(biggest.amount)} — masher khoroch er boro ongsho. '
            'Boro kena age theke plan kore alada taka jomiye koro, hothat kore na.',
        taka(biggest.amount),
      ));
    }

    out.add(_Suggestion(
      Icons.lightbulb_outline,
      'Kivabe khoroch korba — simple rule',
      '50% dorkari (basa, khabar, transport), 30% iccha (adda, gaming, shopping), '
          '20% saving. Protidin AI bar e khoroch likhe rakho — hisab thaklei khoroch kome.',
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
          'in simple English mixed with Bangla words: where spending is high, '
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
                const NewBadge(),
              ],
            ),
          ),
          body: !hasData
              ? EmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Age kichu khoroch add koro',
                  body: 'Khoroch add korlei ekhane bolbo kothay beshi jacche, '
                      'ki komabe, protidin koto khoroch korbe — A to Z.',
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
                                Pulse(
                                  child: AppIcon(Icons.auto_awesome,
                                      color: ink.lime),
                                ),
                                const SizedBox(width: DTSpacing.sm),
                                Text('Ei masher hisab',
                                    style: theme.textTheme.titleLarge
                                        ?.copyWith(color: ink.onForest)),
                                const SizedBox(width: DTSpacing.sm),
                                const NewBadge(),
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
                                : Text('AI ke jiggesh koro',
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
                      Text('AI ekhn kaj korche na — niche local hisab dilam.',
                          style: theme.textTheme.bodySmall),
                    ],
                    const SectionHeader('Suggestions', isNew: true),
                    for (var i = 0; i < suggestions.length; i++)
                      ScaleIn(
                        index: i,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: K.s12),
                          padding: const EdgeInsets.all(K.s16),
                          decoration: BoxDecoration(
                            color: ink.surface,
                            borderRadius: BorderRadius.circular(K.r24),
                            border: Border.all(color: ink.line),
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
                                        child: PressScale(
                                          onTap: () async {
                                            await store.setCategoryLimit(
                                                suggestions[i].categoryId!,
                                                suggestions[i].limitValue ?? 0);
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(SnackBar(
                                                      content: Text(
                                                          'Limit set: ${taka(suggestions[i].limitValue ?? 0)}')));
                                            }
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: DTSpacing.md,
                                                vertical: DTSpacing.sm),
                                            decoration: BoxDecoration(
                                                color: ink.lime,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        DTRadius.pill)),
                                            child: Text('Apply as limit',
                                                style: theme
                                                    .textTheme.labelMedium
                                                    ?.copyWith(
                                                        color: ink.onLime)),
                                          ),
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
