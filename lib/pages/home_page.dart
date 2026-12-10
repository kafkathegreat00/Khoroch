// ignore_for_file: type=lint, deprecated_member_use
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/command.dart';
import '../services/groq.dart';
import '../services/parser.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/category_picker.dart';
import '../widgets/motion.dart';
import 'debts_page.dart';
import 'edit_page.dart';
import 'listening_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';
import '../widgets/salu_icons.dart';

/// App shell — floating pill navigation, sliding spring indicator.
/// Order: Home, Debts, Insights, Settings.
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
    final pages = <Widget>[
      _Dashboard(store: widget.store),
      DebtsPage(store: widget.store),
      StatsPage(store: widget.store),
      SettingsPage(store: widget.store),
    ];
    return Scaffold(
      // Composer docks above the keyboard via viewInsets;
      // the nav pill slides underneath it.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: widget.store,
          builder: (context, _) {
            if (!widget.store.loaded) return const _LoadingSkeleton();
            // Pages stay alive (search/composer survive tab switches)
            // and crossfade + drift when the tab changes.
            return Stack(
              children: [
                for (var i = 0; i < pages.length; i++)
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: i != _tab,
                      child: AnimatedOpacity(
                        duration: K.med,
                        curve: K.ease,
                        opacity: i == _tab ? 1 : 0,
                        child: AnimatedSlide(
                          duration: K.med,
                          curve: K.ease,
                          offset: i == _tab
                              ? Offset.zero
                              : Offset(i < _tab ? -0.035 : 0.035, 0),
                          child: pages[i],
                        ),
                      ),
                    ),
                  ),
              ],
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
          onChanged: (i) {
            if (i == _tab) return;
            HapticFeedback.selectionClick();
            setState(() => _tab = i);
          },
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
    final items = <({SaluIconKind icon, SaluIconKind activeIcon, String label})>[
      (icon: SaluIconKind.home, activeIcon: SaluIconKind.home, label: 'Home'),
      (
        icon: SaluIconKind.debts,
        activeIcon: SaluIconKind.debts,
        label: 'Debts'
      ),
      (
        icon: SaluIconKind.insights,
        activeIcon: SaluIconKind.insights,
        label: 'Insights'
      ),
      (
        icon: SaluIconKind.settings,
        activeIcon: SaluIconKind.settings,
        label: 'Settings'
      ),
    ];
    return Container(
      height: 66,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: ink.text.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth / items.length;
          return Stack(
            children: [
              // Sliding indicator with a spring settle + squash.
              AnimatedPositioned(
                duration: const Duration(milliseconds: 420),
                curve: K.spring,
                left: w * index,
                width: w,
                top: 0,
                bottom: 0,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(index),
                  tween: Tween(begin: 0.82, end: 1),
                  duration: K.med,
                  curve: K.spring,
                  builder: (context, s, child) => Transform.scale(
                    scaleX: s,
                    scaleY: 2 - s > 1.12 ? 1.12 : 2 - s,
                    child: child,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: ink.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: PressScale(
                        shrink: 0.88,
                        haptic: false,
                        onTap: () => onChanged(i),
                        child: SizedBox(
                          height: 56,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedSwitcher(
                                duration: K.med,
                                switchInCurve: K.spring,
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(
                                  scale: anim,
                                  child: FadeTransition(
                                      opacity: anim, child: child),
                                ),
                                child: SaluIcon(
                                  i == index
                                      ? items[i].activeIcon
                                      : items[i].icon,
                                  key: ValueKey(i == index),
                                  size: i == index ? 24 : 22,
                                  color: i == index
                                      ? ink.onPrimary
                                      : ink.textMuted,
                                  active: i == index,
                                ),
                              ),
                              const SizedBox(height: 2),
                              AnimatedDefaultTextStyle(
                                duration: K.fast,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: i == index
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  letterSpacing: 0.2,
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

/// Words that mean "do something / answer me", not "log this expense".
bool _looksLikeCommand(String text) {
  final t = text.trim().toLowerCase();
  if (t.isEmpty) return false;
  if (t.contains('?')) return true;
  const starts = [
    'delete', 'remove', 'edit', 'change', 'update', 'pin', 'unpin',
    'set ', 'show', 'list', 'how much', 'how many', 'total', 'undo',
    'mark', 'settle', 'add category', 'create category', 'rename',
    'move', 'make it', 'koto', 'kototaka', 'koto taka',
  ];
  for (final s in starts) {
    if (t.startsWith(s)) return true;
  }
  const contains = [
    'delete last', 'remove last', 'last expense', 'budget set',
    'set budget', 'how much did', 'how much have', 'ajke koto',
    'ei mashe koto', 'this month on', 'spent on',
  ];
  for (final s in contains) {
    if (t.contains(s)) return true;
  }
  return false;
}

String _greeting(int hour) {
  if (hour < 5) return 'Still up,';
  if (hour < 12) return 'Good morning,';
  if (hour < 17) return 'Good afternoon,';
  if (hour < 21) return 'Good evening,';
  return 'Good night,';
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
  final FocusNode _typedFocus = FocusNode();
  String? _filterCategory;
  String? _chosenCategory; // user override — beats the guess, always
  DateTime? _chosenDate; // picked tarikh — beats parsed date
  bool _busy = false;
  String _busyLabel = 'Understanding…';

  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    _typedFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _typed.dispose();
    _search.dispose();
    _typedFocus.dispose();
    super.dispose();
  }

  GroqService _groq() => GroqService(
        store.groqApiKey,
        preferredModel: store.groqModel.isEmpty ? null : store.groqModel,
        onModelUsed: (m) => store.setGroqModel(m),
      );

  void _snack(String message, {VoidCallback? onUndo}) {
    if (!mounted) return;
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

  Future<bool> _confirmActions(List<AiAction> actions) async {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ink.bg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(K.r28)),
        title: Text('Do this?', style: theme.textTheme.headlineMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final a in actions)
              Padding(
                padding: const EdgeInsets.only(bottom: K.s12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SaluIcon(
                      a.destructive
                          ? SaluIconKind.delete
                          : SaluIconKind.spark,
                      size: 20,
                      color: a.destructive ? ink.danger : ink.primary,
                    ),
                    const SizedBox(width: K.s12),
                    Expanded(
                        child: Text(a.summary,
                            style: theme.textTheme.bodyMedium)),
                  ],
                ),
              ),
          ],
        ),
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
                  borderRadius: BorderRadius.circular(999)),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Do it'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _showReply(String reply) async {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ink.bg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(K.r28)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration:
                  BoxDecoration(color: ink.primary, shape: BoxShape.circle),
              child: SaluIcon(SaluIconKind.spark,
                  color: ink.onPrimary, size: 24),
            ),
            const SizedBox(height: K.s16),
            Text(reply,
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontSize: 22, height: 1.35)),
          ],
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ink.primary,
              foregroundColor: ink.onPrimary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _clearComposer() {
    _typed.clear();
    setState(() {
      _chosenCategory = null;
      _chosenDate = null;
    });
  }

  Future<void> _pickComposerDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _chosenDate ?? now,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      HapticFeedback.selectionClick();
      setState(() => _chosenDate = picked);
    }
  }

  /// Snapshot diff → undo that removes what was created and
  /// restores what was deleted.
  VoidCallback? _undoFor(
    Map<String, Expense> beforeE,
    Map<String, Debt> beforeD,
  ) {
    final afterE = {for (final e in store.expenses) e.id: e};
    final afterD = {for (final d in store.debts) d.id: d};
    final createdE =
        afterE.values.where((e) => !beforeE.containsKey(e.id)).toList();
    final createdD =
        afterD.values.where((d) => !beforeD.containsKey(d.id)).toList();
    final deletedE =
        beforeE.values.where((e) => !afterE.containsKey(e.id)).toList();
    final deletedD =
        beforeD.values.where((d) => !afterD.containsKey(d.id)).toList();
    if (createdE.isEmpty &&
        createdD.isEmpty &&
        deletedE.isEmpty &&
        deletedD.isEmpty) {
      return null;
    }
    return () async {
      for (final e in createdE) {
        await store.removeExpense(e.id);
      }
      for (final d in createdD) {
        await store.removeDebt(d.id);
      }
      for (final e in deletedE) {
        await store.addExpense(e);
      }
      for (final d in deletedD) {
        await store.addDebt(d);
      }
    };
  }

  Future<void> _saveLocalEntries(List<ParsedEntry> entries,
      {String? note}) async {
    final created = await store.addEntries(entries);
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    final parts = <String>[
      for (final e in created.expenses) '${e.note} · ${taka(e.amount)}',
      for (final d in created.debts)
        d.direction == DebtDirection.owedToMe
            ? '${d.person} owes you ${taka(d.amount)}'
            : 'You owe ${d.person} ${taka(d.amount)}',
    ];
    _snack(
      note == null ? 'Saved: ${parts.join('  ·  ')}' : '${parts.join('  ·  ')}\n$note',
      onUndo: () async {
        for (final e in created.expenses) {
          await store.removeExpense(e.id);
        }
        for (final d in created.debts) {
          await store.removeDebt(d.id);
        }
      },
    );
  }

  Future<void> _submit(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _busy) return;
    final isCommand = _looksLikeCommand(text);

    // The user picked a tarikh — that date wins over everything.
    if (!isCommand && _chosenDate != null) {
      final entries = parseLocallyAll(text);
      if (entries.isNotEmpty) {
        final date = _chosenDate!;
        final chosen = _chosenCategory;
        _clearComposer();
        _typedFocus.unfocus();
        await _saveLocalEntries([
          for (final e in entries)
            ParsedEntry(
              kind: e.kind,
              amount: e.amount,
              categoryId:
                  (chosen != null && entries.length == 1)
                      ? chosen
                      : e.categoryId,
              note: e.note,
              date: date,
              person: e.person,
              direction: e.direction,
            ),
        ]);
        return;
      }
    }

    // The user picked a category by hand — that choice wins over
    // every guess. Save the previewed entry exactly as shown.
    if (!isCommand && _chosenCategory != null) {
      final entries = parseLocallyAll(text);
      if (entries.length == 1 && entries.first.kind == EntryKind.expense) {
        final e = entries.first;
        final chosen = _chosenCategory!;
        _clearComposer();
        _typedFocus.unfocus();
        await _saveLocalEntries([
          ParsedEntry(
            kind: EntryKind.expense,
            amount: e.amount,
            categoryId: chosen,
            note: e.note,
            date: e.date,
          ),
        ]);
        return;
      }
    }

    setState(() {
      _busy = true;
      _busyLabel = isCommand ? 'Thinking…' : 'Understanding…';
    });
    AiCommandResult result;
    try {
      result = store.groqApiKey.trim().isNotEmpty
          ? await interpretCommand(_groq(), store, text)
          : interpretLocalCommand(store, text);
    } catch (_) {
      result = interpretLocalCommand(store, text);
    }
    if (!mounted) return;
    setState(() => _busy = false);

    final reply = result.reply;
    final error = result.error;
    final hasReply = reply != null && reply.trim().isNotEmpty;

    if (result.actions.isEmpty) {
      if (hasReply) {
        _clearComposer();
        _typedFocus.unfocus();
        await _showReply(reply.trim());
        return;
      }
      // AI couldn't / offline — the local parser still can.
      final entries = parseLocallyAll(text);
      if (entries.isNotEmpty) {
        _clearComposer();
        _typedFocus.unfocus();
        await _saveLocalEntries(entries,
            note: error != null && error.trim().isNotEmpty
                ? '(offline parser used)'
                : null);
        return;
      }
      if (error != null && error.trim().isNotEmpty) {
        _snack(error.trim());
        return;
      }
      // Nothing understood — open the editor, words kept.
      _clearComposer();
      _typedFocus.unfocus();
      await Navigator.of(context).push(
        KPageRoute(builder: (_) => EditPage(store: store, initialNote: text)),
      );
      return;
    }

    if (result.needsConfirm || result.actions.any((a) => a.destructive)) {
      final ok = await _confirmActions(result.actions);
      if (!mounted) return;
      if (!ok) return; // text stays — user can edit and retry
    }

    final beforeE = {for (final e in store.expenses) e.id: e};
    final beforeD = {for (final d in store.debts) d.id: d};
    setState(() {
      _busy = true;
      _busyLabel = 'Doing it…';
    });
    String message;
    try {
      message = await executeAiActions(store, result.actions);
    } catch (_) {
      message = 'That did not work. Try saying it another way.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _clearComposer();
    _typedFocus.unfocus();
    HapticFeedback.mediumImpact();
    final undo = _undoFor(beforeE, beforeD);
    if (hasReply && reply.trim().length > 90) {
      await _showReply(reply.trim());
      if (message.trim().isNotEmpty) _snack(message.trim(), onUndo: undo);
    } else {
      final combined = [
        if (message.trim().isNotEmpty) message.trim(),
        if (hasReply) reply.trim(),
      ].join('\n');
      _snack(combined.isEmpty ? 'Done' : combined, onUndo: undo);
    }
  }

  Future<void> _listen() async {
    if (_busy) return;
    _typedFocus.unfocus();
    final message = await Navigator.of(context).push<String>(
      KPageRoute<String>(builder: (_) => ListeningPage(store: store)),
    );
    if (!mounted) return;
    if (message != null && message.trim().isNotEmpty) {
      HapticFeedback.mediumImpact();
      _snack(message.trim());
    }
  }

  Future<void> _deleteWithUndo(Expense e) async {
    await store.removeExpense(e.id);
    _snack('${e.note} deleted', onUndo: () => store.addExpense(e));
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

  void _applySuggestion(String note) {
    final amount = extractAmount(_typed.text);
    final next = amount != null && amount > 0
        ? '${amount.round()} $note'
        : note;
    _typed.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    setState(() {});
  }

  void _applyAmountChip(int value) {
    final text = _typed.text.trim();
    final String next;
    if (RegExp(r'\d').hasMatch(text)) {
      next = text.replaceFirst(RegExp(r'\d+(?:\.\d+)?'), '$value');
    } else if (text.isEmpty) {
      next = '$value ';
    } else {
      next = '$value $text';
    }
    _typed.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    setState(() {});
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
        final weekTotal =
            store.last7Days.fold<double>(0, (s, d) => s + d.total);
        final lastMonth = store.lastMonthTotal;
        final delta = lastMonth > 0
            ? ((store.monthTotal - lastMonth) / lastMonth * 100).round()
            : null;
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
        final monthGone = now.day / daysInMonth;

        // Live typing preview.
        final text = _typed.text.trim();
        final isCommand = _looksLikeCommand(text);
        final preview = (!isCommand && text.isNotEmpty)
            ? parseLocallyAll(text)
            : const <ParsedEntry>[];
        final previewAmount = preview.isNotEmpty
            ? preview.fold<double>(0, (s, e) => s + e.amount)
            : extractAmount(text);
        var guess = preview.isNotEmpty
            ? preview.first.categoryId
            : extractCategoryId(text);
        if (!store.categories.any((c) => c.id == guess)) guess = 'other';
        final selectedCategory = _chosenCategory ?? guess;
        final previewTitle = preview.isNotEmpty
            ? preview.map((e) => e.note).join(' · ')
            : cleanNote(text);
        final composerOpen = _typedFocus.hasFocus || text.isNotEmpty;
        final query = text.toLowerCase();
        final suggestions = store.recentNotes
            .where((n) =>
                n.trim().isNotEmpty &&
                n.toLowerCase() != query &&
                (query.isEmpty ||
                    n.toLowerCase().contains(
                        query.replaceAll(RegExp(r'[\d\s]+'), '')) ||
                    query.length < 3))
            .take(6)
            .toList();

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
                      // ---- Poster homepage: typography is the UI ----
                      StaggerIn(
                        index: 0,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                InkDotsArrival(
                                  colors: [
                                    for (final c in store.categories.take(7))
                                      c.ink,
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  '${weekdays[now.weekday - 1]} · ${now.day} ${months[now.month - 1]}'
                                      .toUpperCase(),
                                  style: theme.textTheme.labelSmall
                                      ?.copyWith(letterSpacing: 1.6),
                                ),
                              ],
                            ),
                            const SizedBox(height: K.s32),
                            RevealText(
                              text: _greeting(now.hour),
                              style: theme.textTheme.displayMedium!
                                  .copyWith(fontSize: 38, height: 1.04),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: RevealText(
                                    text: store.userName,
                                    style: theme.textTheme.displayMedium!
                                        .copyWith(
                                      fontSize: 38,
                                      height: 1.04,
                                      fontStyle: FontStyle.italic,
                                      color: ink.accent,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.only(left: 4, bottom: 8),
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0, end: 1),
                                    duration:
                                        const Duration(milliseconds: 900),
                                    curve: K.ease,
                                    builder: (context, t, _) =>
                                        Transform.scale(
                                      scale: t,
                                      child: Container(
                                        width: 11,
                                        height: 11,
                                        decoration: BoxDecoration(
                                          color: ink.accent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: K.s24),
                            // Cinematic ink panel: one loud thing,
                            // everything else on the page stays quiet.
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(
                                  K.s24, K.s24, K.s24, K.s24),
                              decoration: BoxDecoration(
                                color: ink.text,
                                borderRadius:
                                    BorderRadius.circular(K.r28),
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${months[now.month - 1]} so far'
                                            .toUpperCase(),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: ink.bg
                                              .withValues(alpha: 0.62),
                                          letterSpacing: 2.2,
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          color: ink.accent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: K.s8),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: AnimatedTaka(
                                      value: store.monthTotal,
                                      format: taka,
                                      style: theme.textTheme.displayLarge!
                                          .copyWith(
                                              fontSize: 68,
                                              height: 1.0,
                                              color: ink.bg),
                                    ),
                                  ),
                                  const SizedBox(height: K.s12),
                                  TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0, end: 1),
                                    duration:
                                        const Duration(milliseconds: 1000),
                                    curve: K.ease,
                                    builder: (context, t, _) =>
                                        FractionallySizedBox(
                                      widthFactor: t,
                                      alignment: Alignment.centerLeft,
                                      child: Container(
                                          height: 2, color: ink.accent),
                                    ),
                                  ),
                                  const SizedBox(height: K.s12),
                                  Text(
                                    delta == null
                                        ? 'spent this month'
                                        : delta >= 0
                                            ? '$delta% more than last month'
                                            : '${-delta}% less than last month',
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(
                                      fontStyle: FontStyle.italic,
                                      color:
                                          ink.bg.withValues(alpha: 0.72),
                                    ),
                                  ),
                                  const SizedBox(height: K.s24),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text('TODAY',
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                        color: ink.bg
                                                            .withValues(
                                                                alpha:
                                                                    0.62))),
                                            AnimatedTaka(
                                              value: store.todayTotal,
                                              format: taka,
                                              style: theme.textTheme
                                                  .headlineMedium!
                                                  .copyWith(
                                                      fontSize: 28,
                                                      color: ink.bg),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                          width: 1,
                                          height: 52,
                                          color: ink.bg
                                              .withValues(alpha: 0.18)),
                                      const SizedBox(width: K.s24),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text('THIS WEEK',
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                        color: ink.bg
                                                            .withValues(
                                                                alpha:
                                                                    0.62))),
                                            AnimatedTaka(
                                              value: weekTotal,
                                              format: taka,
                                              style: theme.textTheme
                                                  .headlineMedium!
                                                  .copyWith(
                                                      fontSize: 28,
                                                      color: ink.bg),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ---- Category ink ribbon (the signature) ----
                      if (byCat.isNotEmpty) ...[
                        const SizedBox(height: K.s24),
                        StaggerIn(
                          index: 2,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: Row(
                              children: [
                                for (final entry in byCat)
                                  Expanded(
                                    flex: math.max(
                                        1, (entry.value * 100).round()),
                                    child: AnimatedContainer(
                                      duration: K.slower,
                                      curve: K.ease,
                                      height: 10,
                                      color:
                                          store.categoryById(entry.key).ink,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      // ---- Safe to spend / budget pace ----
                      if (budget > 0) ...[
                        const SizedBox(height: K.s24),
                        StaggerIn(
                          index: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('SAFE TO SPEND / DAY',
                                            style:
                                                theme.textTheme.labelSmall),
                                        AnimatedTaka(
                                          value: safe ?? 0,
                                          format: taka,
                                          style: theme
                                              .textTheme.headlineMedium!
                                              .copyWith(
                                            fontSize: 34,
                                            color: budgetLeft < 0
                                                ? ink.danger
                                                : ink.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                          budgetLeft >= 0
                                              ? 'LEFT'
                                              : 'OVER BUDGET',
                                          style: theme.textTheme.labelSmall),
                                      AnimatedTaka(
                                        value: budgetLeft.abs(),
                                        format: taka,
                                        style: theme.textTheme.titleMedium!
                                            .copyWith(
                                          fontSize: 19,
                                          color: budgetLeft < 0
                                              ? ink.danger
                                              : ink.text,
                                        ),
                                      ),
                                      Text('of ${taka(budget)}',
                                          style: theme.textTheme.bodySmall),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: K.s12),
                              LayoutBuilder(
                                builder: (context, constraints) => Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    GrowBar(
                                      fraction: store.monthTotal / budget,
                                      color: budgetLeft < 0
                                          ? ink.danger
                                          : ink.primary,
                                      height: 8,
                                    ),
                                    // Where the month itself has reached.
                                    Positioned(
                                      left: constraints.maxWidth *
                                              monthGone.clamp(0.0, 1.0) -
                                          1,
                                      top: -3,
                                      child: Container(
                                        width: 2,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          color: ink.text,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: K.s8),
                              Text(
                                budgetLeft < 0
                                    ? 'Over budget — the bar passed the month marker long ago.'
                                    : pace > 0.12
                                        ? 'Spending faster than the month is passing.'
                                        : pace < -0.12
                                            ? 'Comfortably behind the month marker. Good pace.'
                                            : 'Right on pace with the month.',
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
                      ] else if (store.expenses.isNotEmpty) ...[
                        const SizedBox(height: K.s24),
                        StaggerIn(
                          index: 3,
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('DAILY AVERAGE',
                                        style: theme.textTheme.labelSmall),
                                    AnimatedTaka(
                                      value: store.dailyAverageThisMonth,
                                      format: taka,
                                      style: theme.textTheme.headlineMedium!
                                          .copyWith(fontSize: 28),
                                    ),
                                  ],
                                ),
                              ),
                              if (store.biggestThisMonth != null)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('BIGGEST THIS MONTH',
                                        style: theme.textTheme.labelSmall),
                                    Text(
                                      '${store.biggestThisMonth!.note} · ${taka(store.biggestThisMonth!.amount)}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                              color: ink.text,
                                              fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],

                      // ---- Where it went (tap = filter) ----
                      if (byCat.isNotEmpty) ...[
                        const SizedBox(height: K.s32),
                        StaggerIn(
                          index: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('WHERE IT WENT',
                                  style: theme.textTheme.labelSmall),
                              const SizedBox(height: K.s12),
                              for (final entry in byCat.take(4))
                                PressScale(
                                  shrink: 0.985,
                                  onTap: () => setState(() =>
                                      _filterCategory =
                                          _filterCategory == entry.key
                                              ? null
                                              : entry.key),
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.only(bottom: K.s12),
                                    child: Row(
                                      children: [
                                        AnimatedContainer(
                                          duration: K.med,
                                          curve: K.ease,
                                          width: _filterCategory == entry.key
                                              ? 6
                                              : 3,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: store
                                                .categoryById(entry.key)
                                                .ink,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                        ),
                                        const SizedBox(width: K.s12),
                                        SaluIcon(
                                            store.categoryById(entry.key).icon,
                                            size: 19,
                                            color: store
                                                .categoryById(entry.key)
                                                .ink),
                                        const SizedBox(width: K.s8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    store
                                                        .categoryById(
                                                            entry.key)
                                                        .label,
                                                    style: theme
                                                        .textTheme.bodySmall
                                                        ?.copyWith(
                                                      color: ink.text,
                                                      fontWeight:
                                                          _filterCategory ==
                                                                  entry.key
                                                              ? FontWeight.w800
                                                              : FontWeight.w600,
                                                    ),
                                                  ),
                                                  const Spacer(),
                                                  AnimatedTaka(
                                                    value: entry.value,
                                                    format: taka,
                                                    style: theme
                                                        .textTheme.bodySmall!
                                                        .copyWith(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: ink.text,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: K.s4),
                                              GrowBar(
                                                fraction:
                                                    entry.value / maxCat,
                                                color: store
                                                    .categoryById(entry.key)
                                                    .ink,
                                                height: 5,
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
                        ),
                      ],

                      // ---- Search + category filter ----
                      const SizedBox(height: K.s16),
                      StaggerIn(
                        index: 5,
                        child: Column(
                          children: [
                            TextField(
                              controller: _search,
                              onChanged: (_) => setState(() {}),
                              textInputAction: TextInputAction.search,
                              style: theme.textTheme.bodyMedium,
                              decoration: InputDecoration(
                                hintText: 'Search expenses…',
                                prefixIcon: SaluIcon(SaluIconKind.search,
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
                                          child: SaluIcon(SaluIconKind.close,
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
                                      icon: c.icon,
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
                        onVoice: _listen,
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
                          final dayTotal = visible
                              .where((x) =>
                                  dayLabel(x.date) == dayLabel(e.date))
                              .fold<double>(0, (s, x) => s + x.amount);
                          return StaggerIn(
                            index: i,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (showDay) ...[
                                  if (i > 0) const SizedBox(height: K.s24),
                                  Row(
                                    children: [
                                      Text(dayLabel(e.date).toUpperCase(),
                                          style:
                                              theme.textTheme.labelSmall),
                                      const Spacer(),
                                      Text(taka(dayTotal),
                                          style: theme.textTheme.labelSmall),
                                    ],
                                  ),
                                  const SizedBox(height: K.s8),
                                ],
                                _ExpenseRow(
                                  store: store,
                                  expense: e,
                                  onTap: () => Navigator.of(context).push(
                                    KPageRoute(
                                        builder: (_) => EditPage(
                                            store: store, existing: e)),
                                  ),
                                  onPin: () {
                                    HapticFeedback.selectionClick();
                                    store.updateExpense(
                                        e.copyWith(pinned: !e.pinned));
                                  },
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

            // ---- AI composer: type or speak, expense or command ----
            AnimatedPadding(
              duration: K.med,
              curve: K.ease,
              padding: EdgeInsets.fromLTRB(
                K.s16,
                K.s8,
                K.s16,
                K.s8 +
                    (_typedFocus.hasFocus
                        ? MediaQuery.viewInsetsOf(context).bottom
                        : 0),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSize(
                    duration: K.med,
                    curve: K.ease,
                    alignment: Alignment.bottomCenter,
                    child: !composerOpen
                        ? const SizedBox(width: double.infinity)
                        : Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: K.s8),
                            padding: const EdgeInsets.all(K.s16),
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius: BorderRadius.circular(K.r28),
                            ),
                            child: ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxHeight: 320),
                              child: SingleChildScrollView(
                                child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (text.isEmpty) ...[
                                  Text('TRY ASKING',
                                      style: theme.textTheme.labelSmall),
                                  const SizedBox(height: K.s8),
                                  Wrap(
                                    spacing: K.s8,
                                    runSpacing: K.s8,
                                    children: [
                                      _MiniChip(
                                        label: 'How much today?',
                                        icon: SaluIconKind.spark,
                                        onTap: () =>
                                            _submit('How much did I spend today?'),
                                      ),
                                      _MiniChip(
                                        label: 'This month on food?',
                                        icon: SaluIconKind.spark,
                                        onTap: () => _submit(
                                            'How much did I spend this month on food?'),
                                      ),
                                      if (store.lastExpense != null)
                                        _MiniChip(
                                          label: 'Delete last entry',
                                          icon: SaluIconKind.delete,
                                          onTap: () => _submit(
                                              'Delete the last expense'),
                                        ),
                                    ],
                                  ),
                                ] else if (isCommand) ...[
                                  Row(
                                    children: [
                                      SaluIcon(SaluIconKind.spark,
                                          color: ink.primary, size: 20),
                                      const SizedBox(width: K.s8),
                                      Expanded(
                                        child: Text(
                                          'AI command — I will understand and act. Anything destructive asks first.',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(color: ink.text),
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else ...[
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      AnimatedSwitcher(
                                        duration: K.fast,
                                        child: Text(
                                          previewAmount != null &&
                                                  previewAmount > 0
                                              ? taka(previewAmount)
                                              : '৳—',
                                          key: ValueKey(previewAmount),
                                          style: theme
                                              .textTheme.headlineMedium
                                              ?.copyWith(fontSize: 30),
                                        ),
                                      ),
                                      const SizedBox(width: K.s12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              previewTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            Text(
                                              preview.length > 1
                                                  ? '${preview.length} entries · ${dayLabel(_chosenDate ?? preview.first.date)}'
                                                  : dayLabel(_chosenDate ??
                                                      extractDate(text)),
                                              style:
                                                  theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: K.s12),
                                  if (preview.length > 1)
                                    Text(
                                      'Several entries — each gets its own category. Review in AI Voice to change them.',
                                      style: theme.textTheme.bodySmall,
                                    )
                                  else if (preview.isNotEmpty &&
                                      preview.first.kind == EntryKind.debt)
                                    Text(
                                      preview.first.direction ==
                                              DebtDirection.iOwe
                                          ? 'Debt — you owe ${preview.first.person ?? 'someone'}'
                                          : 'Debt — ${preview.first.person ?? 'someone'} owes you',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                              color: ink.text,
                                              fontWeight: FontWeight.w700),
                                    )
                                  else ...[
                                    Text(
                                      _chosenCategory != null
                                          ? 'CATEGORY — YOUR PICK'
                                          : 'CATEGORY — TAP TO CHANGE',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    const SizedBox(height: K.s8),
                                    CategoryPicker(
                                      store: store,
                                      selectedId: selectedCategory,
                                      onChanged: (id) => setState(
                                          () => _chosenCategory = id),
                                    ),
                                  ],
                                ],
                                if (!isCommand) ...[
                                  const SizedBox(height: K.s12),
                                  Text('DATE',
                                      style: theme.textTheme.labelSmall),
                                  const SizedBox(height: K.s8),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        _MiniChip(
                                          label: 'Today',
                                          icon: SaluIconKind.calendar,
                                          onTap: () => setState(() =>
                                              _chosenDate = DateTime.now()),
                                        ),
                                        const SizedBox(width: K.s8),
                                        _MiniChip(
                                          label: 'Yesterday',
                                          onTap: () => setState(() =>
                                              _chosenDate = DateTime.now()
                                                  .subtract(const Duration(
                                                      days: 1))),
                                        ),
                                        const SizedBox(width: K.s8),
                                        _MiniChip(
                                          label: _chosenDate == null
                                              ? 'Pick date'
                                              : dayLabel(_chosenDate!),
                                          icon: SaluIconKind.calendar,
                                          onTap: _pickComposerDate,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: K.s12),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        for (final v in const [
                                          50, 100, 200, 500, 1000
                                        ]) ...[
                                          _MiniChip(
                                            label: taka(v.toDouble()),
                                            onTap: () => _applyAmountChip(v),
                                          ),
                                          const SizedBox(width: K.s8),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                                if (suggestions.isNotEmpty &&
                                    !isCommand) ...[
                                  const SizedBox(height: K.s12),
                                  Text('RECENT',
                                      style: theme.textTheme.labelSmall),
                                  const SizedBox(height: K.s8),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        for (final n in suggestions) ...[
                                          _MiniChip(
                                            label: n,
                                            icon: SaluIconKind.history,
                                            onTap: () => _applySuggestion(n),
                                          ),
                                          const SizedBox(width: K.s8),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                                ),
                              ),
                            ),
                          ),
                  ),
                  AnimatedContainer(
                    duration: K.med,
                    curve: K.ease,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: ink.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _busy || _typedFocus.hasFocus
                            ? ink.primary.withValues(alpha: 0.55)
                            : Colors.transparent,
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: ink.text.withValues(alpha: 0.07),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        PressScale(
                          shrink: 0.88,
                          onTap: _listen,
                          child: AnimatedContainer(
                            duration: K.med,
                            curve: K.ease,
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: ink.primary,
                              shape: BoxShape.circle,
                            ),
                            child: SaluIcon(SaluIconKind.mic,
                                color: ink.onPrimary, size: 24),
                          ),
                        ),
                        const SizedBox(width: K.s8),
                        Expanded(
                          child: TextField(
                            controller: _typed,
                            focusNode: _typedFocus,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(fontSize: 16),
                            textInputAction: TextInputAction.send,
                            keyboardType: TextInputType.text,
                            autocorrect: false,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: _submit,
                            decoration: const InputDecoration(
                              hintText: 'Add or ask anything…',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        AnimatedSwitcher(
                          duration: K.fast,
                          switchInCurve: K.spring,
                          transitionBuilder: (child, anim) => ScaleTransition(
                            scale: anim,
                            child: FadeTransition(opacity: anim, child: child),
                          ),
                          child: _busy
                              ? Padding(
                                  key: const ValueKey('thinking'),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: K.s12),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ThinkingDots(color: ink.primary),
                                      const SizedBox(width: K.s8),
                                      Text(_busyLabel,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                  color: ink.primary,
                                                  fontWeight:
                                                      FontWeight.w700)),
                                    ],
                                  ),
                                )
                              : PressScale(
                                  key: const ValueKey('send'),
                                  shrink: 0.85,
                                  onTap: text.isEmpty
                                      ? null
                                      : () => _submit(_typed.text),
                                  child: AnimatedContainer(
                                    duration: K.fast,
                                    curve: K.ease,
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: text.isEmpty
                                          ? ink.surface2
                                          : ink.text,
                                      shape: BoxShape.circle,
                                    ),
                                    child: SaluIcon(SaluIconKind.up,
                                        color: text.isEmpty
                                            ? ink.textMuted
                                            : ink.bg,
                                        size: 23),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final SaluIconKind? icon;
  final VoidCallback onTap;
  const _MiniChip({required this.label, this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return PressScale(
      shrink: 0.92,
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: K.s12, vertical: K.s8),
        decoration: BoxDecoration(
          color: ink.bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              SaluIcon(icon!, size: 15, color: ink.primary),
              const SizedBox(width: K.s4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: ink.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final SaluIconKind? icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _FilterChip({
    required this.label,
    this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return PressScale(
      shrink: 0.92,
      onTap: onTap,
      child: AnimatedContainer(
        duration: K.med,
        curve: K.ease,
        padding:
            const EdgeInsets.symmetric(horizontal: K.s16, vertical: K.s8),
        decoration: BoxDecoration(
          color: selected ? color : ink.surface,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              SaluIcon(icon!,
                  size: 16, color: selected ? Colors.white : color),
              const SizedBox(width: K.s4),
            ],
            AnimatedDefaultTextStyle(
              duration: K.fast,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: selected ? Colors.white : ink.textMuted,
              ),
              child: Text(label),
            ),
          ],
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
        decoration: BoxDecoration(
          color: ink.danger.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(K.r16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('Delete',
                style: TextStyle(
                    color: ink.danger, fontWeight: FontWeight.w800)),
            const SizedBox(width: K.s8),
            SaluIcon(SaluIconKind.delete, color: ink.danger),
          ],
        ),
      ),
      child: PressScale(
        shrink: 0.985,
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: K.s8),
          padding: const EdgeInsets.fromLTRB(K.s16, K.s12, K.s8, K.s12),
          decoration: BoxDecoration(
            color: ink.surface,
            borderRadius: BorderRadius.circular(K.r16),
            border: Border.all(color: ink.line, width: 1),
          ),
          child: Row(
            children: [
              // Category ink spine.
              AnimatedContainer(
                duration: K.med,
                curve: K.ease,
                width: 3,
                height: 44,
                decoration: BoxDecoration(
                  color: cat.ink,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: K.s12),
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
                child: SaluIcon(cat.icon, size: 21, color: cat.ink),
              ),
              const SizedBox(width: K.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(expense.note,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                              color: cat.ink, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: K.s4),
                        Text(cat.label, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
              AnimatedTaka(
                value: expense.amount,
                format: taka,
                style: theme.textTheme.titleMedium!.copyWith(fontSize: 18),
              ),
              PressScale(
                shrink: 0.82,
                haptic: false,
                onTap: onPin,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: AnimatedSwitcher(
                    duration: K.med,
                    switchInCurve: K.spring,
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: SaluIcon(
                      expense.pinned
                          ? SaluIconKind.pin
                          : SaluIconKind.pin,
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
  final VoidCallback onVoice;
  const _EmptyState({
    required this.searching,
    required this.onClear,
    required this.onVoice,
  });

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
            curve: K.spring,
            builder: (context, t, child) => Transform.scale(
              scale: 0.7 + 0.3 * t.clamp(0.0, 1.0),
              child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
            ),
            child: SaluIcon(
              searching
                  ? SaluIconKind.searchOff
                  : SaluIconKind.receipt,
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
                : 'Tap the mic and say it in Bangla — '
                    '“ajke 120 taka rickshaw”. Or type it below, '
                    'or ask “how much today?”',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: K.s24),
          PressScale(
            onTap: searching ? onClear : onVoice,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: K.s24, vertical: K.s12),
              decoration: BoxDecoration(
                color: searching ? ink.surface : ink.primary,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SaluIcon(
                    searching
                        ? SaluIconKind.close
                        : SaluIconKind.mic,
                    size: 19,
                    color: searching ? ink.text : ink.onPrimary,
                  ),
                  const SizedBox(width: K.s8),
                  Text(
                    searching ? 'Clear filter' : 'Say an expense',
                    style: theme.textTheme.titleMedium?.copyWith(
                        color: searching ? ink.text : ink.onPrimary),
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
