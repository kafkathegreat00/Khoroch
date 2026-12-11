// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/command.dart';
import '../services/groq.dart';
import '../services/parser.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/motion.dart';
import '../widgets/spendrova.dart';
import 'debts_page.dart';
import 'edit_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';

/// App shell — Spendrova pill nav: four icons in a light-grey
/// pill, active icon in a charcoal circle. Order: Home, Debts,
/// Insights, Settings. Nothing floats, nothing hides.
class HomePage extends StatefulWidget {
  final Store store;
  const HomePage({super.key, required this.store});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  int _tab = 0;

  /// Tab-switch motion: the incoming page fades in from 55% and
  /// rises 2% on the spring, every switch. The IndexedStack
  /// stays mounted, so each tab keeps its scroll position and
  /// state — only the transition animates.
  late final AnimationController _tabFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    value: 1,
  );

  Store get store => widget.store;

  @override
  void dispose() {
    _tabFade.dispose();
    super.dispose();
  }

  void _openAdd() {
    Navigator.of(context).push(
      KPageRoute(builder: (_) => EditPage(store: store)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final pages = <Widget>[
      _Dashboard(store: store, onAdd: _openAdd),
      DebtsPage(store: store),
      StatsPage(store: store, onAdd: _openAdd),
      SettingsPage(store: store),
    ];
    return Scaffold(
      body: FadeTransition(
        opacity: _tabFade.drive(
          Tween(begin: 0.55, end: 1.0).chain(CurveTween(curve: K.ease)),
        ),
        child: SlideTransition(
          position: _tabFade.drive(
            Tween(begin: const Offset(0, 0.02), end: Offset.zero)
                .chain(CurveTween(curve: K.spring)),
          ),
          child: IndexedStack(index: _tab, children: pages),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, K.s16),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: ink.surface2,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                for (var i = 0; i < 4; i++)
                  Expanded(
                    child: PressScale(
                      onTap: () {
                        if (i == _tab) return;
                        HapticFeedback.selectionClick();
                        setState(() => _tab = i);
                        _tabFade.forward(from: 0);
                      },
                      child: Center(
                        child: AnimatedContainer(
                          duration: K.fast,
                          curve: K.spring,
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _tab == i ? ink.primary : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: SpringPop(
                            popped: _tab == i,
                            child: AppIcon(
                              const [
                                CupertinoIcons.house,
                                CupertinoIcons.person_2,
                                CupertinoIcons.chart_pie,
                                CupertinoIcons.gear,
                              ][i],
                              size: 24,
                              color: _tab == i ? ink.onPrimary : ink.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

bool _looksLikeCommand(String text) {
  final t = text.trim().toLowerCase();
  if (t.isEmpty) return false;
  if (t.contains('?')) return true;
  const starts = [
    'delete',
    'remove',
    'edit',
    'change',
    'update',
    'pin',
    'unpin',
    'set ',
    'show',
    'list',
    'how much',
    'how many',
    'total',
    'undo',
    'mark',
    'settle',
    'add category',
    'create category',
    'rename',
    'move',
    'make it',
    'koto',
    'kototaka',
    'koto taka',
  ];
  for (final s in starts) {
    if (t.startsWith(s)) return true;
  }
  const contains = [
    'delete last',
    'remove last',
    'last expense',
    'budget set',
    'set budget',
    'how much did',
    'how much have',
    'ajke koto',
    'ei mashe koto',
    'this month on',
    'spent on',
  ];
  for (final s in contains) {
    if (t.contains(s)) return true;
  }
  return false;
}

class _Dashboard extends StatefulWidget {
  final Store store;
  final VoidCallback onAdd;
  const _Dashboard({required this.store, required this.onAdd});

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  final TextEditingController _typed = TextEditingController();
  final FocusNode _typedFocus = FocusNode();
  String? _chosenCategory; // user override — beats the guess, always
  DateTime? _chosenDate; // picked tarikh — beats parsed date
  bool _busy = false;
  String _busyLabel = 'Understanding…';

  /// The AI is one small icon button in the AppBar. It is closed
  /// by default — the homepage is clean typography, nothing else.
  /// Tap the sparkles to spring the composer open, tap again to
  /// collapse it.
  bool _aiOpen = false;

  /// Recent shows the first few expenses; See all springs the
  /// rest open in place.
  bool _showAll = false;

  /// Calendar month view — which month is shown, and which day
  /// is selected (defaults to today).
  DateTime _calMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _calSelected;

  /// "Saved ✓" flash: springs in after a save, fades after a beat.
  int _flashCount = 0;
  bool _flashVisible = false;
  Timer? _flashTimer;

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
    _typedFocus.dispose();
    _flashTimer?.cancel();
    super.dispose();
  }

  /// Rebuild the dashboard — used by the composer body, which
  /// lives in its own widget and cannot call setState directly.
  void refresh() => setState(() {});

  /// Pick a category override for the composer.
  void chooseCategory(String id) => setState(() => _chosenCategory = id);

  /// The AI toggle: spring the composer open and focus the field,
  /// or collapse it and let the keyboard fall away.
  void _toggleAi() {
    HapticFeedback.selectionClick();
    setState(() => _aiOpen = !_aiOpen);
    if (_aiOpen) {
      _typedFocus.requestFocus();
    } else {
      _typedFocus.unfocus();
    }
  }

  /// One small spring-in confirmation after a save, then it
  /// quietly goes away on its own.
  void _flashSaved() {
    _flashTimer?.cancel();
    setState(() {
      _flashCount++;
      _flashVisible = true;
    });
    _flashTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _flashVisible = false);
    });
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
        backgroundColor: ink.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.r16)),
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
                    AppIcon(
                      a.destructive
                          ? CupertinoIcons.trash
                          : CupertinoIcons.sparkles,
                      size: 20,
                      color: a.destructive ? ink.danger : ink.primary,
                    ),
                    const SizedBox(width: K.s12),
                    Expanded(
                      child: Text(a.summary, style: theme.textTheme.bodyMedium),
                    ),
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
        backgroundColor: ink.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.r16)),
        title: Text('AI', style: theme.textTheme.headlineMedium),
        content: Text(reply, style: theme.textTheme.bodyMedium),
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
    _flashSaved();
    if (!mounted) return;
    final parts = <String>[
      for (final e in created.expenses) '${e.note} · ${taka(e.amount)}',
      for (final d in created.debts)
        d.direction == DebtDirection.owedToMe
            ? '${d.person} owes you ${taka(d.amount)}'
            : 'You owe ${d.person} ${taka(d.amount)}',
    ];
    _snack(
      note == null
          ? 'Saved: ${parts.join('  ·  ')}'
          : '${parts.join('  ·  ')}\n$note',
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
              categoryId: (chosen != null && entries.length == 1)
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
      if (!ok) return;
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

  Future<void> _deleteWithUndo(Expense e) async {
    await store.removeExpense(e.id);
    HapticFeedback.mediumImpact();
    _snack('${e.note} deleted', onUndo: () => store.addExpense(e));
  }

  /// Recent expenses, newest first. No search, no filters on the
  /// homepage — that was the clutter. Six rows, or all of them
  /// once See all is tapped.
  static const int _recentCount = 6;

  List<Expense> get _recent {
    final all = store.expenses;
    if (_showAll) return all;
    return all.take(_recentCount).toList();
  }

  /// Day -> spent, for the calendar month being shown.
  Map<int, double> get _calDayTotals {
    final map = <int, double>{};
    for (final e in store.expenses) {
      if (e.date.year == _calMonth.year && e.date.month == _calMonth.month) {
        map[e.date.day] = (map[e.date.day] ?? 0) + e.amount;
      }
    }
    return map;
  }

  /// The selected calendar day — today by default.
  DateTime get _calSelectedDay {
    final now = DateTime.now();
    return _calSelected ?? DateTime(now.year, now.month, now.day);
  }

  /// Expenses on the selected calendar day, newest first.
  List<Expense> get _calSelectedExpenses {
    final sel = _calSelectedDay;
    return store.expenses
        .where((e) =>
            e.date.year == sel.year &&
            e.date.month == sel.month &&
            e.date.day == sel.day)
        .toList();
  }

  void _applySuggestion(String note) {
    final amount = extractAmount(_typed.text);
    final next =
        amount != null && amount > 0 ? '${amount.round()} $note' : note;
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

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final weekTotal =
            store.last7Days.fold<double>(0, (s, d) => s + d.total);
        final safe = store.safeToSpendPerDay;

        final greeting = greetingFor(now);
        final delta = store.lastMonthTotal > 0
            ? (store.monthTotal - store.lastMonthTotal) / store.lastMonthTotal
            : 0.0;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Home'),
            actions: [
              // The AI is one small minimal icon — charcoal when its
              // composer is open, plain ink when closed. Tap to
              // spring it open, tap again to collapse it.
              PressScale(
                onTap: _toggleAi,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: SpringPop(
                    popped: _aiOpen,
                    scale: 1.15,
                    child: AppIcon(
                      CupertinoIcons.sparkles,
                      size: 22,
                      color: _aiOpen ? ink.primary : ink.text,
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onAdd,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(CupertinoIcons.plus, size: 18, color: ink.primary),
                    const SizedBox(width: 2),
                    Text('Add',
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
            padding: const EdgeInsets.only(bottom: 110),
            children: [
              // ---- (1) Hero: bright lime Spendrova card. Big
              // percent, thick hatched bar, dark charcoal text.
              // The hero card is always lime, so its colours are
              // fixed charcoal-on-lime in both themes.
              SpringFadeIn(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, 0),
                  padding: const EdgeInsets.all(K.s20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCEF62E),
                    borderRadius: BorderRadius.circular(K.r28),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$greeting, ${store.userName}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFF201F1F)
                                    .withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                          if (store.lastMonthTotal > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF201F1F),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                delta >= 0
                                    ? '+${(delta * 100).round()}% vs last month'
                                    : '−${(-delta * 100).round()}% vs last month',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: K.s12),
                      if (store.monthlyBudget > 0) ...[
                        Text(
                          '${(budgetPercent(store.monthTotal, store.monthlyBudget) * 100).round()}%',
                          style: theme.textTheme.displayLarge?.copyWith(
                            color: const Color(0xFF201F1F),
                            fontSize: 44,
                          ),
                        ),
                        const SizedBox(height: K.s4),
                        Text(
                          'of your ${taka(store.monthlyBudget)} budget used',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF201F1F),
                          ),
                        ),
                      ] else ...[
                        AnimatedTaka(
                          value: store.monthTotal,
                          style: theme.textTheme.displayLarge?.copyWith(
                            color: const Color(0xFF201F1F),
                            fontSize: 44,
                          ),
                          format: (v) =>
                              '৳${v.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                        ),
                        const SizedBox(height: K.s4),
                        Text(
                          'Spent this month',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF201F1F),
                          ),
                        ),
                      ],
                      const SizedBox(height: K.s16),
                      HatchedProgressBar(
                        value: store.monthlyBudget > 0
                            ? budgetPercent(
                                store.monthTotal, store.monthlyBudget)
                            : (store.lastMonthTotal > 0
                                ? (store.monthTotal / store.lastMonthTotal)
                                    .clamp(0.0, 1.0)
                                : 0.0),
                        fill: const Color(0xFF201F1F),
                        track: Colors.white,
                        height: 14,
                      ),
                      const SizedBox(height: K.s12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              store.monthlyBudget > 0
                                  ? '${taka(store.monthTotal)} of ${taka(store.monthlyBudget)}'
                                  : '${taka(store.monthTotal)} this month',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: const Color(0xFF201F1F),
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Text(
                            store.monthlyBudget > 0
                                ? '${taka(store.monthlyBudget - store.monthTotal)} left'
                                : '${taka(store.lastMonthTotal)} last month',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: const Color(0xFF201F1F),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // ---- (2) Summary: a few clean lines, no card ----
              SpringFadeIn(
                delay: const Duration(milliseconds: 70),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(K.s16, K.s24, K.s16, 0),
                  child: Column(
                    children: [
                      Divider(height: 1, color: ink.line),
                      _SummaryLine(
                        label: 'Today',
                        value: taka(store.todayTotal),
                      ),
                      _SummaryLine(
                        label: 'This week',
                        value: taka(weekTotal),
                      ),
                      _SummaryLine(
                        label: 'Safe to spend per day',
                        value: safe == null ? 'Set a budget' : taka(safe),
                        last: true,
                      ),
                    ],
                  ),
                ),
              ),
              // ---- AI composer: hidden behind the sparkles button.
              // Tap it in the AppBar and it springs open; tap again
              // and it collapses. The homepage stays clean while
              // it is closed — no big card sitting on it.
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: K.spring,
                alignment: Alignment.topCenter,
                child: _aiOpen
                    ? AnimatedOpacity(
                        opacity: 1,
                        duration: const Duration(milliseconds: 200),
                        curve: K.ease,
                        child: Container(
                          margin:
                              const EdgeInsets.fromLTRB(K.s16, K.s24, K.s16, 0),
                          padding: const EdgeInsets.all(K.s16),
                          decoration: BoxDecoration(
                            color: ink.surface,
                            borderRadius: BorderRadius.circular(K.r16),
                          ),
                          child: _ComposerBody(state: this),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              // ---- (3) Expenses History: Spendrova rows — large
              // amount, coloured dot + category underneath, date
              // at the right, small circular outline edit icon.
              // Six rows, or all of them once See all springs the
              // list open in place.
              SpringFadeIn(
                delay: const Duration(milliseconds: 140),
                child: SectionHeader(
                  'Expenses History',
                  trailing: store.expenses.length > _recentCount
                      ? TextButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() => _showAll = !_showAll);
                          },
                          child: Text(
                            _showAll ? 'Show less' : 'See all',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: ink.primary,
                              fontSize: 15,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              SpringFadeIn(
                delay: const Duration(milliseconds: 180),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: K.spring,
                  alignment: Alignment.topCenter,
                  child: _recent.isEmpty
                      ? Padding(
                          padding:
                              const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('No expenses yet',
                                  style: theme.textTheme.headlineSmall),
                              const SizedBox(height: K.s4),
                              Text(
                                'Tap the sparkles to type one with the AI, or tap Add.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: ink.textMuted,
                                ),
                              ),
                              const SizedBox(height: K.s16),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: ink.primary,
                                  foregroundColor: ink.onPrimary,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999)),
                                ),
                                onPressed: widget.onAdd,
                                child: const Text('Add your first expense'),
                              ),
                            ],
                          ),
                        )
                      : Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: K.s16),
                          child: Column(
                            children: [
                              for (var i = 0; i < _recent.length; i++) ...[
                                if (i > 0) Divider(height: 1, color: ink.line),
                                SpringFadeIn(
                                  key: ValueKey('row-${_recent[i].id}'),
                                  delay: Duration(
                                      milliseconds: (i * 40).clamp(0, 240)),
                                  child: Dismissible(
                                    key: ValueKey(_recent[i].id),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      color: ink.danger,
                                      alignment: Alignment.centerRight,
                                      padding:
                                          const EdgeInsets.only(right: K.s16),
                                      child: AppIcon(CupertinoIcons.trash,
                                          size: 20, color: Colors.white),
                                    ),
                                    onDismissed: (_) =>
                                        _deleteWithUndo(_recent[i]),
                                    child: _ExpenseRow(
                                      expense: _recent[i],
                                      category: store
                                          .categoryById(_recent[i].categoryId),
                                      onTap: () => Navigator.of(context).push(
                                        KPageRoute(
                                          builder: (_) => EditPage(
                                              store: store,
                                              existing: _recent[i]),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
              ),
              // ---- (4) Calendar: month view, lime dates that
              // have expenses, tap a day to see what it cost.
              SpringFadeIn(
                delay: const Duration(milliseconds: 220),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader('Calendar'),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: K.s16),
                      padding: const EdgeInsets.all(K.s16),
                      decoration: BoxDecoration(
                        color: ink.surface,
                        borderRadius: BorderRadius.circular(K.r20),
                      ),
                      child: CalendarMonth(
                        month: _calMonth,
                        dayTotals: _calDayTotals,
                        selected: _calSelectedDay,
                        onMonthChanged: (m) => setState(() => _calMonth = m),
                        onDaySelected: (d) => setState(() => _calSelected = d),
                      ),
                    ),
                    const SizedBox(height: K.s12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: K.s16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  dayLabel(_calSelectedDay),
                                  style: theme.textTheme.headlineSmall,
                                ),
                              ),
                              Text(
                                taka(_calSelectedExpenses.fold<double>(
                                    0, (s, e) => s + e.amount)),
                                style: theme.textTheme.headlineSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: K.s8),
                          if (_calSelectedExpenses.isEmpty)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Nothing spent on this day.',
                                style: theme.textTheme.bodySmall,
                              ),
                            )
                          else
                            for (final e in _calSelectedExpenses)
                              _ExpenseRow(
                                expense: e,
                                category: store.categoryById(e.categoryId),
                                onTap: () => Navigator.of(context).push(
                                  KPageRoute(
                                    builder: (_) =>
                                        EditPage(store: store, existing: e),
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // ---- (5) This month by category: Spendrova
              // progress rows — "৳424 of ৳920 spent".
              if (store.monthByCategory.isNotEmpty)
                SpringFadeIn(
                  delay: const Duration(milliseconds: 260),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader('This month by category'),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: K.s16),
                        padding: const EdgeInsets.symmetric(
                            horizontal: K.s16, vertical: K.s8),
                        decoration: BoxDecoration(
                          color: ink.surface,
                          borderRadius: BorderRadius.circular(K.r20),
                        ),
                        child: Column(
                          children: [
                            for (final e in store.monthByCategory)
                              CategoryProgressRow(
                                label: store.categoryById(e.key).label,
                                dot: store.categoryById(e.key).ink,
                                spent: e.value,
                                target: store.monthlyBudget > 0
                                    ? store.monthlyBudget
                                    : store.monthTotal,
                                targetLabel: store.monthlyBudget > 0
                                    ? 'budget'
                                    : 'this month',
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// One clean summary line: muted label left, value right,
/// hairline underneath. No card, no background — typography
/// is the structure.
class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;
  final bool last;
  const _SummaryLine({
    required this.label,
    required this.value,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Text(label,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: ink.textMuted)),
              const Spacer(),
              Text(value,
                  style: theme.textTheme.headlineSmall?.copyWith(fontSize: 17)),
            ],
          ),
        ),
        if (!last) Divider(height: 1, color: ink.line),
      ],
    );
  }
}

/// The AI composer body — the full typing experience, shown only
/// when the sparkles button springs it open. It reads the
/// dashboard state (same file, so private access) so the live
/// preview, chips and suggestions work exactly as before.
class _ComposerBody extends StatelessWidget {
  final _DashboardState state;
  const _ComposerBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final store = state.store;

    // Live typing preview.
    final text = state._typed.text.trim();
    final isCommand = _looksLikeCommand(text);
    final preview = (!isCommand && text.isNotEmpty)
        ? parseLocallyAll(text)
        : const <ParsedEntry>[];
    final previewAmount = preview.isNotEmpty
        ? preview.fold<double>(0, (s, e) => s + e.amount)
        : extractAmount(text);
    var guess =
        preview.isNotEmpty ? preview.first.categoryId : extractCategoryId(text);
    if (!store.categories.any((c) => c.id == guess)) guess = 'other';
    final selectedCategory = state._chosenCategory ?? guess;
    final previewTitle = preview.isNotEmpty
        ? preview.map((e) => e.note).join(' · ')
        : cleanNote(text);
    final query = text.toLowerCase();
    final suggestions = store.recentNotes
        .where((n) =>
            n.trim().isNotEmpty &&
            n.toLowerCase() != query &&
            (query.isEmpty ||
                n
                    .toLowerCase()
                    .contains(query.replaceAll(RegExp(r'[\d\s]+'), '')) ||
                query.length < 3))
        .take(6)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(CupertinoIcons.sparkles, size: 20, color: ink.primary),
            const SizedBox(width: K.s8),
            Expanded(
              child: TextField(
                controller: state._typed,
                focusNode: state._typedFocus,
                textInputAction: TextInputAction.send,
                onSubmitted: state._submit,
                onChanged: (_) => state.refresh(),
                decoration: InputDecoration(
                  hintText: state._busy
                      ? state._busyLabel
                      : 'Type in Bangla… e.g. cha 50',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            const SizedBox(width: K.s8),
            state._busy
                ? const ThinkingDots()
                : PressScale(
                    onTap: () => state._submit(state._typed.text),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: ink.primary,
                        shape: BoxShape.circle,
                      ),
                      child: AppIcon(CupertinoIcons.arrow_up,
                          size: 20, color: ink.onPrimary),
                    ),
                  ),
          ],
        ),
        if (previewTitle.trim().isNotEmpty || previewAmount != null) ...[
          const SizedBox(height: K.s12),
          Row(
            children: [
              if (previewAmount != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: ink.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    taka(previewAmount),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: ink.primary,
                    ),
                  ),
                ),
              if (previewTitle.trim().isNotEmpty) ...[
                const SizedBox(width: K.s8),
                Expanded(
                  child: Text(
                    previewTitle,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              PressScale(
                onTap: state._pickComposerDate,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: ink.surface2,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(CupertinoIcons.calendar,
                          size: 14, color: ink.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        state._chosenDate == null
                            ? 'Today'
                            : dayLabel(state._chosenDate!),
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: K.s12),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final c in store.categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: PressScale(
                      onTap: () => state.chooseCategory(c.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: selectedCategory == c.id
                              ? ink.primary
                              : ink.surface2,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          c.label,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontSize: 13,
                            color: selectedCategory == c.id
                                ? ink.onPrimary
                                : ink.text,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: K.s12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in suggestions.take(4))
                PressScale(
                  onTap: () => state._applySuggestion(s),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: ink.line),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(s, style: theme.textTheme.labelMedium),
                  ),
                ),
            ],
          ),
        ],
        if (state._typed.text.trim().isEmpty) ...[
          const SizedBox(height: K.s12),
          Wrap(
            spacing: 6,
            children: [
              for (final v in [20, 50, 100, 500])
                PressScale(
                  onTap: () => state._applyAmountChip(v),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: ink.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '৳$v',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: ink.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: K.s8),
        Text(
          'Type messy Bangla — the AI splits it into separate expenses, fixes titles and dates.',
          style: theme.textTheme.bodySmall,
        ),
        if (state._flashVisible)
          SpringFadeIn(
            key: ValueKey(state._flashCount),
            child: Padding(
              padding: const EdgeInsets.only(top: K.s12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: ink.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(CupertinoIcons.checkmark,
                        size: 14, color: ink.primary),
                    const SizedBox(width: 4),
                    Text(
                      'Saved',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: ink.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// One Spendrova history row: title on top, coloured dot +
/// category underneath, large amount at the right with the date
/// under it, and a small circular outline edit icon. Tap the row
/// or the icon to open it. Nothing hidden.
class _ExpenseRow extends StatelessWidget {
  final Expense expense;
  final CategoryDef category;
  final VoidCallback onTap;
  const _ExpenseRow({
    required this.expense,
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.note.isEmpty ? category.label : expense.note,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: category.ink,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        category.label,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (expense.pinned) ...[
                        const SizedBox(width: 6),
                        Text('· Pinned', style: theme.textTheme.bodySmall),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: K.s8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  taka(expense.amount),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dayLabel(expense.date),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(width: K.s12),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: ink.line),
              ),
              child: AppIcon(CupertinoIcons.pencil,
                  size: 14, color: ink.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
