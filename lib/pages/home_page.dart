// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/groq.dart';
import '../services/parser.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';
import 'debts_page.dart';
import 'edit_page.dart';
import 'listening_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';

/// App shell: floating pill navigation with a sliding indicator,
/// pages crossfade/slide between each other.
class HomePage extends StatefulWidget {
  final Store store;
  const HomePage({super.key, required this.store});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final pages = [
      _Dashboard(store: widget.store),
      StatsPage(store: widget.store),
      DebtsPage(store: widget.store),
      SettingsPage(store: widget.store),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: widget.store,
          builder: (context, _) {
            if (!widget.store.loaded) return const _LoadingSkeleton();
            return AnimatedSwitcher(
              duration: K.med,
              switchInCurve: K.ease,
              switchOutCurve: K.ease,
              transitionBuilder: (child, animation) {
                final slide = Tween(
                  begin: const Offset(0.03, 0),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: slide, child: child),
                );
              },
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: pages[_tab],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: Container(
        color: ink.bg,
        padding: EdgeInsets.fromLTRB(
          K.s24,
          K.s8,
          K.s24,
          MediaQuery.paddingOf(context).bottom + K.s12,
        ),
        child: _FloatingNav(
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
      ),
    );
  }
}

class _FloatingNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const _FloatingNav({required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final items = <({IconData icon, IconData activeIcon, String label})>[
      (
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Home'
      ),
      (
        icon: Icons.insights_outlined,
        activeIcon: Icons.insights_rounded,
        label: 'Insights'
      ),
      (
        icon: Icons.handshake_outlined,
        activeIcon: Icons.handshake_rounded,
        label: 'Debts'
      ),
      (
        icon: Icons.tune_outlined,
        activeIcon: Icons.tune_rounded,
        label: 'Settings'
      ),
    ];
    return Container(
      height: 64,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: ink.text.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth / items.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: K.med,
                curve: Curves.easeOutBack,
                left: w * index,
                width: w,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: ink.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: PressScale(
                        shrink: 0.9,
                        onTap: () => onChanged(i),
                        child: SizedBox(
                          height: 54,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedSwitcher(
                                duration: K.fast,
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(
                                        scale: anim, child: child),
                                child: Icon(
                                  i == index
                                      ? items[i].activeIcon
                                      : items[i].icon,
                                  key: ValueKey(i == index),
                                  size: 22,
                                  color: i == index
                                      ? ink.onPrimary
                                      : ink.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              AnimatedDefaultTextStyle(
                                duration: K.fast,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: i == index
                                      ? ink.onPrimary
                                      : ink.textMuted,
                                ),
                                child: Text(items[i].label),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Dashboard extends StatefulWidget {
  final Store store;
  const _Dashboard({required this.store});

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  final TextEditingController _typed = TextEditingController();
  final TextEditingController _search = TextEditingController();
  String? _filterCategory;
  bool _parsing = false;
  String _parsingLabel = 'Understanding…';

  Store get store => widget.store;

  @override
  void dispose() {
    _typed.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _handleText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _parsing) return;
    setState(() {
      _parsing = true;
      _parsingLabel = 'Understanding…';
    });

    List<ParsedEntry> entries = const [];
    String? groqError;
    final groq = GroqService(store.groqApiKey);
    if (groq.hasKey) {
      final result = await groq.parseAll(trimmed, store.categories);
      entries = result.entries;
      groqError = result.error;
    }
    if (entries.isEmpty) {
      entries = parseLocallyAll(trimmed);
    }
    if (!mounted) return;
    setState(() => _parsing = false);
    _typed.clear();

    if (entries.isEmpty) {
      // Nothing understood — open the editor with the words kept,
      // so nothing the user said is ever lost.
      await Navigator.of(context).push(
        fadeSlideRoute(EditPage(store: store, initialNote: trimmed)),
      );
      return;
    }

    final created = await store.addEntries(entries);
    HapticFeedback.mediumImpact();
    if (!mounted) return;

    final parts = <String>[];
    for (final e in created.expenses) {
      parts.add('${e.note} · ${taka(e.amount)}');
    }
    for (final d in created.debts) {
      parts.add(d.direction == DebtDirection.owedToMe
          ? '${d.person} owes you ${taka(d.amount)}'
          : 'You owe ${d.person} ${taka(d.amount)}');
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          groqError != null
              ? '${parts.join('  ·  ')}\n(Groq unavailable — offline parser used)'
              : 'Saved: ${parts.join('  ·  ')}',
        ),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            for (final e in created.expenses) {
              await store.removeExpense(e.id);
            }
            for (final d in created.debts) {
              await store.removeDebt(d.id);
            }
          },
        ),
      ),
    );
  }

  Future<void> _listen() async {
    final transcript = await Navigator.of(context).push<String>(
      fadeSlideRoute(const ListeningPage(), fullscreen: true),
    );
    if (transcript != null && transcript.trim().isNotEmpty) {
      await _handleText(transcript);
    }
  }

  Future<void> _deleteWithUndo(Expense e) async {
    await store.removeExpense(e.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${e.note} deleted'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => store.addExpense(e),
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
      if (q.isEmpty) return true;
      return e.note.toLowerCase().contains(q) ||
          store.categoryById(e.categoryId).label.toLowerCase().contains(q);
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
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday',
    ];

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final visible = _visible;
        final byCat = store.monthByCategory;
        final maxCat = byCat.isEmpty ? 1.0 : byCat.first.value;
        final budget = store.monthlyBudget;
        final budgetLeft = budget - store.monthTotal;
        final safe = store.safeToSpendPerDay;
        final pace = store.budgetPaceDelta;

        return Column(
          children: [
            Expanded(
              child: CustomScrollView(
                physics: const ClampingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding:
                        const EdgeInsets.fromLTRB(K.s24, K.s24, K.s24, 0),
                    sliver: SliverList.list(children: [
                      StaggerIn(
                        index: 0,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}'
                                  .toUpperCase(),
                              style: theme.textTheme.labelSmall,
                            ),
                            const SizedBox(height: K.s4),
                            RevealText(
                              text: 'Khoroch.',
                              style: theme.textTheme.displayLarge!,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: K.s24),
                      StaggerIn(
                        index: 1,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('SPENT THIS MONTH',
                                      style: theme.textTheme.labelSmall),
                                  AnimatedTaka(
                                    value: store.monthTotal,
                                    format: taka,
                                    style: theme.textTheme.headlineMedium!
                                        .copyWith(fontSize: 44),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('TODAY',
                                    style: theme.textTheme.labelSmall),
                                AnimatedTaka(
                                  value: store.todayTotal,
                                  format: taka,
                                  style: theme.textTheme.titleMedium!
                                      .copyWith(fontSize: 21),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (budget > 0) ...[
                        const SizedBox(height: K.s16),
                        StaggerIn(
                          index: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GrowBar(
                                fraction: store.monthTotal / budget,
                                color:
                                    budgetLeft < 0 ? ink.danger : ink.primary,
                                height: 8,
                              ),
                              const SizedBox(height: K.s8),
                              Text(
                                budgetLeft >= 0
                                    ? '${taka(budgetLeft)} left of ${taka(budget)} budget'
                                        '${safe != null ? ' · ${taka(safe)}/day is safe' : ''}'
                                    : '${taka(-budgetLeft)} over your ${taka(budget)} budget',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: budgetLeft < 0
                                      ? ink.danger
                                      : pace > 0.12
                                          ? ink.warning
                                          : ink.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (byCat.isNotEmpty) ...[
                        const SizedBox(height: K.s32),
                        StaggerIn(
                          index: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('WHERE IT WENT',
                                  style: theme.textTheme.labelSmall),
                              const SizedBox(height: K.s12),
                              for (final entry in byCat.take(4)) ...[
                                Row(
                                  children: [
                                    Icon(store.categoryById(entry.key).icon,
                                        size: 18,
                                        color:
                                            store.categoryById(entry.key).ink),
                                    const SizedBox(width: K.s8),
                                    Text(
                                        store.categoryById(entry.key).label,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: ink.text)),
                                    const Spacer(),
                                    AnimatedTaka(
                                      value: entry.value,
                                      format: taka,
                                      style: theme.textTheme.bodySmall!
                                          .copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: ink.text,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: K.s4),
                                GrowBar(
                                  fraction: entry.value / maxCat,
                                  color: store.categoryById(entry.key).ink,
                                ),
                                const SizedBox(height: K.s12),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: K.s16),
                      StaggerIn(
                        index: 4,
                        child: Column(
                          children: [
                            TextField(
                              controller: _search,
                              onChanged: (_) => setState(() {}),
                              style: theme.textTheme.bodyMedium,
                              decoration: InputDecoration(
                                hintText: 'Search expenses…',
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
                                              color: ink.textMuted, size: 20),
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
                                    label: 'All',
                                    selected: _filterCategory == null,
                                    color: ink.primary,
                                    onTap: () => setState(
                                        () => _filterCategory = null),
                                  ),
                                  for (final c in store.categories) ...[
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
                      padding:
                          const EdgeInsets.fromLTRB(K.s24, 0, K.s24, K.s24),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (showDay) ...[
                                  if (i > 0) const SizedBox(height: K.s24),
                                  Text(dayLabel(e.date).toUpperCase(),
                                      style: theme.textTheme.labelSmall),
                                  const SizedBox(height: K.s8),
                                ],
                                _ExpenseRow(
                                  store: store,
                                  expense: e,
                                  onTap: () => Navigator.of(context).push(
                                    fadeSlideRoute(
                                        EditPage(store: store, existing: e)),
                                  ),
                                  onPin: () => store.updateExpense(
                                      e.copyWith(pinned: !e.pinned)),
                                  onDelete: () => _deleteWithUndo(e),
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
            // Composer: type it, or tap AI Voice and say it.
            Padding(
              padding: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, 0),
              child: AnimatedContainer(
                duration: K.med,
                curve: K.ease,
                padding: const EdgeInsets.only(left: K.s16),
                decoration: BoxDecoration(
                  color: ink.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _parsing
                        ? ink.primary.withValues(alpha: 0.5)
                        : Colors.transparent,
                    width: 1.4,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _typed,
                        style: theme.textTheme.bodyMedium,
                        textInputAction: TextInputAction.done,
                        onSubmitted: _handleText,
                        decoration: const InputDecoration(
                          hintText: 'Type: 120 taka rickshaw',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: K.fast,
                      child: _parsing
                          ? Padding(
                              key: const ValueKey('thinking'),
                              padding: const EdgeInsets.only(right: K.s16),
                              child: ThinkingDots(color: ink.primary),
                            )
                          : PressScale(
                              key: const ValueKey('send'),
                              shrink: 0.88,
                              onTap: () => _handleText(_typed.text),
                              child: Container(
                                width: 44,
                                height: 44,
                                margin: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: ink.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.arrow_upward_rounded,
                                    color: ink.onPrimary, size: 22),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(K.s16, K.s12, K.s16, K.s8),
              child: BottomPill(
                label: _parsing ? _parsingLabel : 'AI Voice',
                icon: Icons.mic_rounded,
                busy: _parsing,
                onTap: _listen,
              ),
            ),
          ],
        );
      },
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
      shrink: 0.93,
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
        child: AnimatedDefaultTextStyle(
          duration: K.fast,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: selected ? Colors.white : ink.textMuted,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  final Store store;
  final Expense expense;
  final VoidCallback onTap;
  final VoidCallback onPin;
  final VoidCallback onDelete;
  const _ExpenseRow({
    required this.store,
    required this.expense,
    required this.onTap,
    required this.onPin,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final cat = store.categoryById(expense.categoryId);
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
        shrink: 0.985,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: K.s12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: ink.line, width: 1)),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: K.med,
                curve: K.ease,
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                      cat.ink.withValues(alpha: 0.13), ink.surface),
                  borderRadius: BorderRadius.circular(K.r12),
                ),
                child: Icon(cat.icon, size: 21, color: cat.ink),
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
              AnimatedTaka(
                value: expense.amount,
                format: taka,
                style: theme.textTheme.titleMedium!.copyWith(fontSize: 18),
              ),
              PressScale(
                shrink: 0.85,
                onTap: onPin,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: AnimatedSwitcher(
                    duration: K.fast,
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      expense.pinned
                          ? Icons.push_pin_rounded
                          : Icons.push_pin_outlined,
                      key: ValueKey(expense.pinned),
                      size: 20,
                      color: expense.pinned ? cat.ink : ink.textMuted,
                    ),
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
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: K.slower,
            curve: Curves.easeOutBack,
            builder: (context, t, child) => Transform.scale(
              scale: 0.7 + 0.3 * t,
              child: Opacity(opacity: t, child: child),
            ),
            child: Icon(
              searching
                  ? Icons.search_off_rounded
                  : Icons.receipt_long_outlined,
              size: 46,
              color: ink.textMuted,
            ),
          ),
          const SizedBox(height: K.s16),
          Text(
            searching ? 'Nothing found' : 'No expenses yet',
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: K.s8),
          Text(
            searching
                ? 'Try another word, or clear the filter.'
                : 'Tap AI Voice and say it in Bangla — '
                    '“ajke 120 taka rickshaw”. The rest is handled.',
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
                child:
                    Text('Clear filter', style: theme.textTheme.titleMedium),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(K.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBlock(width: 120, height: 14),
          SizedBox(height: K.s12),
          ShimmerBlock(width: 210, height: 54),
          SizedBox(height: K.s32),
          ShimmerBlock(width: 150, height: 40),
          SizedBox(height: K.s32),
          ShimmerBlock(width: double.infinity, height: 22),
          SizedBox(height: K.s16),
          ShimmerBlock(width: double.infinity, height: 22),
          SizedBox(height: K.s16),
          ShimmerBlock(width: double.infinity, height: 22),
          SizedBox(height: K.s16),
          ShimmerBlock(width: 240, height: 22),
        ],
      ),
    );
  }
}
