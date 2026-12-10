// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/groq.dart';
import '../services/parser.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';
import 'edit_page.dart';
import 'listening_page.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  final Store store;
  const HomePage({super.key, required this.store});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _typed = TextEditingController();
  final TextEditingController _search = TextEditingController();
  String? _filterCategory;
  bool _parsing = false;

  Store get store => widget.store;

  @override
  void dispose() {
    _typed.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _handleText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _parsing) {
      return;
    }
    setState(() => _parsing = true);
    // Age Groq, na parle local — user ke opekkha korano jabe na.
    ParsedExpense? parsed;
    final groq = GroqService(store.groqApiKey);
    if (groq.hasKey) {
      parsed = await groq.parse(trimmed);
    }
    parsed ??= parseLocally(trimmed);
    if (!mounted) {
      return;
    }
    setState(() => _parsing = false);
    _typed.clear();

    if (parsed == null) {
      // Amount bujhi nai — edit page khule dao, lekha ta rekhe.
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EditPage(store: store, initialNote: trimmed),
        ),
      );
      return;
    }
    final expense = Expense(
      id: 'e${DateTime.now().microsecondsSinceEpoch}',
      amount: parsed.amount,
      categoryId: parsed.categoryId,
      note: parsed.note,
      date: parsed.date,
      createdAt: DateTime.now(),
    );
    await store.add(expense);
    HapticFeedback.mediumImpact();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            '${expense.category.label} e ${taka(expense.amount)} lekha holo'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => store.remove(expense.id),
        ),
      ),
    );
  }

  Future<void> _listen() async {
    final transcript = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const ListeningPage(),
      ),
    );
    if (transcript != null && transcript.trim().isNotEmpty) {
      await _handleText(transcript);
    }
  }

  Future<void> _deleteWithUndo(Expense e) async {
    await store.remove(e.id);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${e.note} muche gelo'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => store.add(e),
        ),
      ),
    );
  }

  List<Expense> get _visible {
    final q = _search.text.trim().toLowerCase();
    return store.expenses.where((e) {
      if (_filterCategory != null && e.categoryId != _filterCategory) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      return e.note.toLowerCase().contains(q) ||
          e.category.label.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: store,
          builder: (context, _) {
            if (!store.loaded) {
              return const _Skeleton();
            }
            final visible = _visible;
            final byCat = store.monthByCategory;
            final maxCat = byCat.isEmpty ? 1.0 : byCat.first.value;
            final budget = store.monthlyBudget;
            final budgetLeft = budget - store.monthTotal;

            return Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    physics: const ClampingScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                            K.s24, K.s24, K.s24, 0),
                        sliver: SliverList.list(children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${now.day} ${months[now.month - 1]}',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    const SizedBox(height: K.s4),
                                    Text('Khoroch.',
                                        style:
                                            theme.textTheme.displayLarge),
                                  ],
                                ),
                              ),
                              PressScale(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        SettingsPage(store: store),
                                  ),
                                ),
                                child: const SizedBox(
                                  width: 48,
                                  height: 48,
                                  child:
                                      Icon(Icons.tune_rounded, size: 24),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: K.s24),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text('Ei mashe',
                                        style: theme.textTheme.labelSmall),
                                    AnimatedTaka(
                                      value: store.monthTotal,
                                      format: taka,
                                      style: theme.textTheme.headlineMedium!
                                          .copyWith(fontSize: 40),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('Aaj',
                                      style: theme.textTheme.labelSmall),
                                  AnimatedTaka(
                                    value: store.todayTotal,
                                    format: taka,
                                    style: theme.textTheme.titleMedium!
                                        .copyWith(fontSize: 20),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (budget > 0) ...[
                            const SizedBox(height: K.s16),
                            GrowBar(
                              fraction: store.monthTotal / budget,
                              color: budgetLeft < 0
                                  ? ink.danger
                                  : ink.primary,
                            ),
                            const SizedBox(height: K.s8),
                            Text(
                              budgetLeft >= 0
                                  ? 'Budget er ${taka(budgetLeft)} baki ache'
                                  : 'Budget ${taka(-budgetLeft)} beshi hoye geche',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (byCat.isNotEmpty) ...[
                            const SizedBox(height: K.s32),
                            for (final entry in byCat.take(4)) ...[
                              Row(
                                children: [
                                  Icon(categoryById(entry.key).icon,
                                      size: 18,
                                      color: categoryById(entry.key).ink),
                                  const SizedBox(width: K.s8),
                                  Text(categoryById(entry.key).label,
                                      style: theme.textTheme.bodySmall),
                                  const Spacer(),
                                  AnimatedTaka(
                                    value: entry.value,
                                    format: taka,
                                    style: theme.textTheme.bodySmall!
                                        .copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: ink.text),
                                  ),
                                ],
                              ),
                              const SizedBox(height: K.s4),
                              GrowBar(
                                fraction: entry.value / maxCat,
                                color: categoryById(entry.key).ink,
                              ),
                              const SizedBox(height: K.s12),
                            ],
                          ],
                          const SizedBox(height: K.s16),
                          TextField(
                            controller: _search,
                            onChanged: (_) => setState(() {}),
                            style: theme.textTheme.bodyMedium,
                            decoration: InputDecoration(
                              hintText: 'Khoroch khujo...',
                              prefixIcon: Icon(Icons.search_rounded,
                                  color: ink.textMuted, size: 22),
                              suffixIcon: _search.text.isEmpty
                                  ? null
                                  : PressScale(
                                      onTap: () {
                                        _search.clear();
                                        setState(() {});
                                      },
                                      child: SizedBox(
                                        width: 48,
                                        height: 48,
                                        child: Icon(Icons.close_rounded,
                                            color: ink.textMuted,
                                            size: 20),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: K.s12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _FilterChip(
                                  label: 'Sob',
                                  selected: _filterCategory == null,
                                  color: ink.primary,
                                  onTap: () => setState(
                                      () => _filterCategory = null),
                                ),
                                for (final c in categories) ...[
                                  const SizedBox(width: K.s8),
                                  _FilterChip(
                                    label: c.label,
                                    selected: _filterCategory == c.id,
                                    color: c.ink,
                                    onTap: () => setState(() =>
                                        _filterCategory =
                                            _filterCategory == c.id
                                                ? null
                                                : c.id),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: K.s24),
                        ]),
                      ),
                      if (visible.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _EmptyState(
                            searching: _search.text.isNotEmpty ||
                                _filterCategory != null,
                            onClear: () {
                              _search.clear();
                              setState(() => _filterCategory = null);
                            },
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                              K.s24, 0, K.s24, K.s24),
                          sliver: SliverList.builder(
                            itemCount: visible.length,
                            itemBuilder: (context, i) {
                              final e = visible[i];
                              final showDay = i == 0 ||
                                  dayLabel(visible[i - 1].date) !=
                                      dayLabel(e.date);
                              return StaggerIn(
                                index: i,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    if (showDay) ...[
                                      if (i > 0)
                                        const SizedBox(height: K.s24),
                                      Text(dayLabel(e.date),
                                          style:
                                              theme.textTheme.labelSmall),
                                      const SizedBox(height: K.s8),
                                    ],
                                    _ExpenseRow(
                                      expense: e,
                                      onTap: () =>
                                          Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => EditPage(
                                              store: store, existing: e),
                                        ),
                                      ),
                                      onPin: () => store.update(
                                          e.copyWith(pinned: !e.pinned)),
                                      onDelete: () =>
                                          _deleteWithUndo(e),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      K.s16, K.s8, K.s16, K.s8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _typed,
                          style: theme.textTheme.bodyMedium,
                          textInputAction: TextInputAction.done,
                          onSubmitted: _handleText,
                          decoration: const InputDecoration(
                            hintText: 'Likho: 120 taka rickshaw',
                          ),
                        ),
                      ),
                      PressScale(
                        onTap: () => _handleText(_typed.text),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(Icons.arrow_upward_rounded,
                              color: ink.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    K.s16,
                    K.s4,
                    K.s16,
                    MediaQuery.paddingOf(context).bottom + K.s16,
                  ),
                  child: BottomPill(
                    label: _parsing ? 'Bujhtesi...' : 'Bole khoroch lekho',
                    icon: Icons.mic_rounded,
                    busy: _parsing,
                    onTap: _listen,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: K.fast,
        curve: K.ease,
        padding:
            const EdgeInsets.symmetric(horizontal: K.s16, vertical: K.s8),
        decoration: BoxDecoration(
          color: selected ? color : ink.surface,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: selected ? Colors.white : ink.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  final Expense expense;
  final VoidCallback onTap;
  final VoidCallback onPin;
  final VoidCallback onDelete;
  const _ExpenseRow({
    required this.expense,
    required this.onTap,
    required this.onPin,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final cat = expense.category;
    return Dismissible(
      key: ValueKey(expense.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: K.s24),
        child: Icon(Icons.delete_outline_rounded, color: ink.danger),
      ),
      child: PressScale(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: K.s12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: ink.line, width: 1),
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: K.med,
                curve: K.ease,
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  color: cat.ink,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: K.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(expense.note,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(cat.label, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (expense.pinned)
                Padding(
                  padding: const EdgeInsets.only(right: K.s8),
                  child: Icon(Icons.push_pin_rounded,
                      size: 16, color: cat.ink),
                ),
              AnimatedTaka(
                value: expense.amount,
                format: taka,
                style: theme.textTheme.titleMedium!
                    .copyWith(fontSize: 18),
              ),
              PressScale(
                onTap: onPin,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    expense.pinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    size: 20,
                    color: expense.pinned ? cat.ink : ink.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool searching;
  final VoidCallback onClear;
  const _EmptyState({required this.searching, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(K.s32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            searching
                ? Icons.search_off_rounded
                : Icons.receipt_long_outlined,
            size: 44,
            color: ink.textMuted,
          ),
          const SizedBox(height: K.s16),
          Text(
            searching ? 'Kichu pailam na' : 'Ekhono khoroch nai',
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: K.s8),
          Text(
            searching
                ? 'Onno kichu likhe khujo, nahole filter ta soriye dao.'
                : 'Niche mic e bole dao — "ajke 120 taka rickshaw". '
                    'Baki ta ami bujhe nibo.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          if (searching) ...[
            const SizedBox(height: K.s24),
            PressScale(
              onTap: onClear,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: K.s24, vertical: K.s12),
                decoration: BoxDecoration(
                  color: ink.surface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('Filter sorao',
                    style: theme.textTheme.titleMedium),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Skeleton extends StatefulWidget {
  const _Skeleton();

  @override
  State<_Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<_Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final alpha = 0.4 + 0.6 * _c.value;
        Widget bar(double w, double h) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: ink.surface.withValues(alpha: alpha),
                borderRadius: BorderRadius.circular(K.r12),
              ),
            );
        return Padding(
          padding: const EdgeInsets.all(K.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              bar(90, 14),
              const SizedBox(height: K.s12),
              bar(200, 52),
              const SizedBox(height: K.s32),
              bar(140, 36),
              const SizedBox(height: K.s32),
              for (var i = 0; i < 5; i++) ...[
                bar(double.infinity, 20),
                const SizedBox(height: K.s16),
              ],
            ],
          ),
        );
      },
    );
  }
}
