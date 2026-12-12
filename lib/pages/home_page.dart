// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/command.dart';
import '../services/groq.dart';
import '../services/parser.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';
import 'debts_page.dart';
import 'edit_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';

/// v7 shell: labelled M3 nav (icon-only nav is confusing — bunq
/// lesson), lime pill indicator, filled icon when selected.
/// Home / Debts / Insights / Settings. The typed-AI bar lives on
/// Home, dominant at the bottom — it is the hero product.
class HomePage extends StatefulWidget {
  final Store store;
  const HomePage({super.key, required this.store});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  Store get store => widget.store;

  void _openAdd() => Navigator.of(context)
      .push(KPageRoute(builder: (_) => EditPage(store: store)));

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    const tabs = <({IconData icon, IconData active, String label})>[
      (icon: Icons.home_outlined, active: Icons.home, label: 'Home'),
      (icon: Icons.people_outline, active: Icons.people, label: 'Debts'),
      (
        icon: Icons.bar_chart_outlined,
        active: Icons.bar_chart,
        label: 'Insights'
      ),
      (
        icon: Icons.settings_outlined,
        active: Icons.settings,
        label: 'Settings'
      ),
    ];
    return Scaffold(
      body: AnimatedSwitcher(
        duration: K.fast,
        switchInCurve: K.ease,
        switchOutCurve: K.exit,
        child: IndexedStack(
          key: ValueKey(_tab),
          index: _tab,
          children: [
            _Dashboard(store: store, onAdd: _openAdd),
            DebtsPage(store: store),
            StatsPage(store: store, onAdd: _openAdd),
            SettingsPage(store: store),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: ink.surface,
          border: Border(top: BorderSide(color: ink.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(K.s12, K.s8, K.s12, K.s8),
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: PressScale(
                      onTap: () {
                        if (i == _tab) return;
                        tapHaptic();
                        setState(() => _tab = i);
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: K.med,
                            curve: K.spring,
                            width: 56,
                            height: 32,
                            decoration: BoxDecoration(
                              color: _tab == i ? ink.lime : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: SpringPop(
                              popped: _tab == i,
                              scale: 1.08,
                              child: AppIcon(
                                _tab == i ? tabs[i].active : tabs[i].icon,
                                size: 23,
                                color: _tab == i ? ink.onLime : ink.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tabs[i].label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: _tab == i ? ink.text : ink.textMuted,
                              fontWeight:
                                  _tab == i ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ],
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
  return contains.any(t.contains);
}

class _Dashboard extends StatefulWidget {
  final Store store;
  final VoidCallback onAdd;
  const _Dashboard({required this.store, required this.onAdd});

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  final _typed = TextEditingController();
  final _focus = FocusNode();
  String? _chosenCategory;
  DateTime? _chosenDate;
  bool _busy = false;
  String _busyLabel = 'Understanding…';
  bool _showAll = false;
  String _wallet = 'All';
  DateTime _calMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _calSelected;
  int _flashCount = 0;
  bool _flashVisible = false;
  Timer? _flashTimer;

  /// Gmail-style undo window: a swiped expense hides instantly but
  /// is only really deleted after 5s, so Undo always works.
  final Set<String> _pendingDeletes = {};
  final Map<String, Timer> _deleteTimers = {};

  Store get store => widget.store;

  void refresh() => setState(() {});
  void chooseCategory(String id) => setState(() => _chosenCategory = id);

  @override
  void dispose() {
    _typed.dispose();
    _focus.dispose();
    _flashTimer?.cancel();
    for (final t in _deleteTimers.values) {
      t.cancel();
    }
    super.dispose();
  }

  GroqService _groq() => GroqService(
        store.groqApiKey,
        preferredModel: store.groqModel.isEmpty ? null : store.groqModel,
        onModelUsed: (m) => store.setGroqModel(m),
      );

  void _snack(String message, {VoidCallback? onUndo}) {
    if (!mounted) return;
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

  void _flashSaved() {
    _flashTimer?.cancel();
    setState(() {
      _flashCount++;
      _flashVisible = true;
    });
    _flashTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _flashVisible = false);
    });
  }

  Future<bool> _confirmActions(List<AiAction> actions) async {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
                          ? Icons.delete_outline
                          : Icons.auto_awesome_outlined,
                      size: 20,
                      color: a.destructive ? ink.danger : ink.text,
                    ),
                    const SizedBox(width: K.s12),
                    Expanded(
                        child:
                            Text(a.summary, style: theme.textTheme.bodyMedium)),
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
        title: Text('Khoroch AI', style: theme.textTheme.headlineMedium),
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _chosenDate ?? now,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      tapHaptic();
      setState(() => _chosenDate = picked);
    }
  }

  VoidCallback? _undoFor(
      Map<String, Expense> beforeE, Map<String, Debt> beforeD) {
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

    if (!isCommand && (_chosenDate != null || _chosenCategory != null)) {
      final entries = parseLocallyAll(text);
      if (entries.isNotEmpty &&
          (_chosenCategory == null || entries.length == 1)) {
        final date = _chosenDate;
        final chosen = _chosenCategory;
        _clearComposer();
        _focus.unfocus();
        await _saveLocalEntries([
          for (final e in entries)
            ParsedEntry(
              kind: e.kind,
              amount: e.amount,
              categoryId: chosen ?? e.categoryId,
              note: e.note,
              date: date ?? e.date,
              person: e.person,
              direction: e.direction,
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
        _focus.unfocus();
        await _showReply(reply.trim());
        return;
      }
      final entries = parseLocallyAll(text);
      if (entries.isNotEmpty) {
        _clearComposer();
        _focus.unfocus();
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
      _focus.unfocus();
      await Navigator.of(context).push(
        KPageRoute(builder: (_) => EditPage(store: store, initialNote: text)),
      );
      return;
    }

    if (result.needsConfirm || result.actions.any((a) => a.destructive)) {
      final ok = await _confirmActions(result.actions);
      if (!mounted || !ok) return;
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
    _focus.unfocus();
    HapticFeedback.mediumImpact();
    _flashSaved();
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

  void _deleteWithUndo(Expense e) {
    HapticFeedback.mediumImpact();
    setState(() => _pendingDeletes.add(e.id));
    _deleteTimers[e.id]?.cancel();
    _deleteTimers[e.id] = Timer(const Duration(seconds: 5), () async {
      _pendingDeletes.remove(e.id);
      await store.removeExpense(e.id);
    });
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      content: Text('${e.note} deleted'),
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () {
          _deleteTimers[e.id]?.cancel();
          if (mounted) setState(() => _pendingDeletes.remove(e.id));
        },
      ),
    ));
  }

  Future<void> _setBudgetDialog() async {
    final controller = TextEditingController(
        text: store.monthlyBudget > 0 ? '${store.monthlyBudget.round()}' : '');
    final ink = InkTone.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Monthly budget'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Budget (৳)',
            hintText: 'e.g. 15000',
          ),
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
            child: const Text('Save budget'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final v = double.tryParse(controller.text.replaceAll(',', '')) ?? 0;
      await store.setBudget(v);
      if (mounted) _snack(v > 0 ? 'Budget set: ${taka(v)}' : 'Budget cleared');
    }
  }

  Map<int, double> get _calDayTotals {
    final map = <int, double>{};
    for (final e in store.expenses) {
      if (e.date.year == _calMonth.year && e.date.month == _calMonth.month) {
        map[e.date.day] = (map[e.date.day] ?? 0) + e.amount;
      }
    }
    return map;
  }

  DateTime get _calSelectedDay {
    final now = DateTime.now();
    return _calSelected ?? DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final budget = store.monthlyBudget;
        final left = budget - store.monthTotal;
        final safe = store.safeToSpendPerDay;
        final weekTotal =
            store.last7Days.fold<double>(0, (s, d) => s + d.total);
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
        final daysLeft = daysInMonth - now.day + 1;

        final visible = store.expenses
            .where((e) => !_pendingDeletes.contains(e.id))
            .toList();
        final feedAll = _wallet == 'All'
            ? visible
            : visible.where((e) => e.wallet == _wallet).toList();
        final feed = _showAll ? feedAll : feedAll.take(8).toList();

        final walletTotals = <String, double>{};
        for (final e in store.expenses) {
          if (e.date.year == now.year && e.date.month == now.month) {
            walletTotals[e.wallet] = (walletTotals[e.wallet] ?? 0) + e.amount;
          }
        }

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                // Header
                FadeUp(
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(K.margin, K.s16, K.margin, 0),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: ink.lime,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            store.userName.isEmpty
                                ? 'S'
                                : store.userName[0].toUpperCase(),
                            style: theme.textTheme.titleLarge
                                ?.copyWith(color: ink.onLime),
                          ),
                        ),
                        const SizedBox(width: K.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${greetingFor(now)},',
                                  style: theme.textTheme.bodySmall),
                              Text(store.userName,
                                  style: theme.textTheme.titleLarge),
                            ],
                          ),
                        ),
                        PressScale(
                          onTap: widget.onAdd,
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: ink.forest,
                              shape: BoxShape.circle,
                            ),
                            child:
                                AppIcon(Icons.add, size: 24, color: ink.lime),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Verdict hero — one number answers "am I okay?"
                FadeUp(
                  index: 1,
                  child: Container(
                    margin:
                        const EdgeInsets.fromLTRB(K.margin, K.s20, K.margin, 0),
                    padding: const EdgeInsets.all(K.s24),
                    decoration: BoxDecoration(
                      color: ink.forest,
                      borderRadius: BorderRadius.circular(K.r32),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: ink.lime,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                budget > 0
                                    ? 'LEFT TO SPEND'
                                    : 'SPENT THIS MONTH',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: ink.onLime,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${now.day}/${daysInMonth}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                  color: ink.onForest.withValues(alpha: 0.7)),
                            ),
                          ],
                        ),
                        const SizedBox(height: K.s16),
                        AnimatedTaka(
                          value: budget > 0 ? left : store.monthTotal,
                          style: theme.textTheme.displayLarge
                              ?.copyWith(color: ink.onForest),
                        ),
                        const SizedBox(height: K.s8),
                        Text(
                          budget > 0
                              ? '${taka(store.monthTotal)} of ${taka(budget)} used · $daysLeft days left'
                                  '${safe != null ? ' · ${taka(safe)}/day' : ''}'
                              : 'Set a budget and this becomes your left-to-spend.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: ink.onForest.withValues(alpha: 0.78),
                          ),
                        ),
                        const SizedBox(height: K.s20),
                        ProgressTrack(
                          value: budget > 0
                              ? budgetPercent(store.monthTotal, budget)
                              : 0,
                          fill: ink.lime,
                          track: ink.onForest.withValues(alpha: 0.18),
                          height: 12,
                        ),
                        const SizedBox(height: K.s16),
                        Row(
                          children: [
                            _HeroStat(
                                label: 'Today', value: taka(store.todayTotal)),
                            _HeroStat(
                                label: 'This week', value: taka(weekTotal)),
                            _HeroStat(
                              label: 'Safe / day',
                              value: safe == null ? '—' : taka(safe),
                            ),
                            PressScale(
                              onTap: _setBudgetDialog,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 9),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color:
                                          ink.onForest.withValues(alpha: 0.35)),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  budget > 0 ? 'Budget' : 'Set budget',
                                  style: theme.textTheme.labelLarge
                                      ?.copyWith(color: ink.onForest),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Category stacked bar (donut lives in Insights)
                if (store.monthByCategory.isNotEmpty)
                  FadeUp(
                    index: 2,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                          K.margin, K.s24, K.margin, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StackedBar(
                            segments: [
                              for (final e in store.monthByCategory.take(6))
                                (
                                  color: store.categoryById(e.key).ink,
                                  value: e.value,
                                ),
                            ],
                          ),
                          const SizedBox(height: K.s12),
                          Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children: [
                              for (final e in store.monthByCategory.take(4))
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: store.categoryById(e.key).ink,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${store.categoryById(e.key).label} ${taka(e.value)}',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(color: ink.text),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                // Wallets — Cash / bKash / Bank
                FadeUp(
                  index: 3,
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(K.margin, K.s20, K.margin, 0),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final w in ['All', 'Cash', 'bKash', 'Bank'])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: PressScale(
                                onTap: () {
                                  tapHaptic();
                                  setState(() => _wallet = w);
                                },
                                child: AnimatedContainer(
                                  duration: K.fast,
                                  curve: K.spring,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                    color:
                                        _wallet == w ? ink.forest : ink.surface,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: ink.line),
                                  ),
                                  child: Text(
                                    w == 'All'
                                        ? 'All wallets'
                                        : '$w · ${taka(walletTotals[w] ?? 0)}',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: _wallet == w
                                          ? ink.onForest
                                          : ink.text,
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
                // Feed
                FadeUp(
                  index: 4,
                  child: SectionHeader(
                    'Recent',
                    trailing: feedAll.length > 8
                        ? TextButton(
                            onPressed: () {
                              tapHaptic();
                              setState(() => _showAll = !_showAll);
                            },
                            child: Text(_showAll ? 'Show less' : 'See all'),
                          )
                        : null,
                  ),
                ),
                FadeUp(
                  index: 5,
                  child: feed.isEmpty
                      ? EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'Your expenses will show up here',
                          body:
                              'Type below in Bangla — "cha 50, rickshaw 80" — and Khoroch organises it.',
                          actionLabel: 'Add manually',
                          onAction: widget.onAdd,
                        )
                      : Container(
                          margin:
                              const EdgeInsets.symmetric(horizontal: K.margin),
                          padding: const EdgeInsets.symmetric(
                              horizontal: K.s16, vertical: K.s8),
                          decoration: BoxDecoration(
                            color: ink.surface,
                            borderRadius: BorderRadius.circular(K.r24),
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < feed.length; i++) ...[
                                if (i > 0) Divider(height: 1, color: ink.line),
                                Dismissible(
                                  key: ValueKey(feed[i].id),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    color: ink.danger,
                                    alignment: Alignment.centerRight,
                                    padding:
                                        const EdgeInsets.only(right: K.s16),
                                    child: const AppIcon(Icons.delete_outline,
                                        size: 22, color: Colors.white),
                                  ),
                                  onDismissed: (_) => _deleteWithUndo(feed[i]),
                                  child: ExpenseRow(
                                    expense: feed[i],
                                    category:
                                        store.categoryById(feed[i].categoryId),
                                    onTap: () => Navigator.of(context).push(
                                      KPageRoute(
                                        builder: (_) => EditPage(
                                            store: store, existing: feed[i]),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
                // Calendar with daily totals
                FadeUp(
                  index: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader('Calendar'),
                      Container(
                        margin:
                            const EdgeInsets.symmetric(horizontal: K.margin),
                        padding: const EdgeInsets.all(K.s16),
                        decoration: BoxDecoration(
                          color: ink.surface,
                          borderRadius: BorderRadius.circular(K.r24),
                        ),
                        child: CalendarMonth(
                          month: _calMonth,
                          dayTotals: _calDayTotals,
                          selected: _calSelectedDay,
                          onMonthChanged: (m) => setState(() => _calMonth = m),
                          onDaySelected: (d) =>
                              setState(() => _calSelected = d),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.margin, K.s12, K.margin, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(dayLabel(_calSelectedDay),
                                  style: theme.textTheme.titleMedium),
                            ),
                            MoneyText(store.totalOn(_calSelectedDay),
                                style: theme.textTheme.headlineSmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _AiBar(
            state: this,
            ink: ink,
            theme: theme,
          ),
        );
      },
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: ink.onForest.withValues(alpha: 0.65))),
          const SizedBox(height: 2),
          Text(value,
              style:
                  theme.textTheme.titleMedium?.copyWith(color: ink.onForest)),
        ],
      ),
    );
  }
}

/// The hero product: a dominant typed-AI bar pinned above the nav.
/// While typing, a review card springs up in a fixed place and
/// restates exactly what will be saved — amount, title, category,
/// date — before Save. Commands skip the card and confirm instead.
class _AiBar extends StatelessWidget {
  final _DashboardState state;
  final InkTone ink;
  final ThemeData theme;
  const _AiBar({required this.state, required this.ink, required this.theme});

  @override
  Widget build(BuildContext context) {
    final store = state.store;
    final text = state._typed.text.trim();
    final isCommand = _looksLikeCommand(text);
    final preview = (!isCommand && text.isNotEmpty)
        ? parseLocallyAll(text)
        : const <ParsedEntry>[];
    final previewTotal = preview.fold<double>(0, (s, e) => s + e.amount);
    var guess =
        preview.isNotEmpty ? preview.first.categoryId : extractCategoryId(text);
    if (!store.categories.any((c) => c.id == guess)) guess = 'other';
    final selectedCategory = state._chosenCategory ?? guess;
    final suggestions =
        text.isEmpty ? store.recentNotes.take(4).toList() : const <String>[];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(K.s12, K.s8, K.s12, K.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state._flashVisible)
              Padding(
                padding: const EdgeInsets.only(bottom: K.s8, left: K.s8),
                child: SpringPop(
                  key: ValueKey(state._flashCount),
                  popped: true,
                  scale: 1.0,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: ink.lime,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('Saved ✓',
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: ink.onLime)),
                  ),
                ),
              ),
            AnimatedSize(
              duration: K.med,
              curve: K.spring,
              alignment: Alignment.bottomCenter,
              child: preview.isEmpty
                  ? const SizedBox.shrink()
                  : Container(
                      margin: const EdgeInsets.only(bottom: K.s8),
                      padding: const EdgeInsets.all(K.s16),
                      decoration: BoxDecoration(
                        color: ink.surface,
                        borderRadius: BorderRadius.circular(K.r24),
                        border: Border.all(color: ink.line),
                        boxShadow: [
                          BoxShadow(
                            color: ink.text.withValues(alpha: 0.10),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AppIcon(Icons.auto_awesome,
                                  size: 16, color: ink.textMuted),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  preview.every((e) =>
                                          e.kind == EntryKind.debt ||
                                          e.categoryId != 'other')
                                      ? 'AI bujhse — check kore Save dao'
                                      : 'Category sure na — niche theke pick koro',
                                  style: theme.textTheme.labelMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: K.s12),
                          for (final e in preview)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      e.kind == EntryKind.debt
                                          ? (e.direction ==
                                                  DebtDirection.owedToMe
                                              ? '${e.person} owes you'
                                              : 'You owe ${e.person}')
                                          : '${e.note} · ${store.categoryById(state._chosenCategory ?? e.categoryId).label}',
                                      style: theme.textTheme.titleMedium,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  MoneyText(e.amount,
                                      style: theme.textTheme.headlineSmall),
                                ],
                              ),
                            ),
                          const SizedBox(height: K.s8),
                          SizedBox(
                            height: 42,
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
                                            horizontal: 14, vertical: 11),
                                        decoration: BoxDecoration(
                                          color: selectedCategory == c.id
                                              ? ink.forest
                                              : ink.surface2,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          c.label,
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                            fontSize: 13,
                                            color: selectedCategory == c.id
                                                ? ink.onForest
                                                : ink.text,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: K.s12),
                          Row(
                            children: [
                              PressScale(
                                onTap: state._pickDate,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: ink.surface2,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppIcon(Icons.calendar_month_outlined,
                                          size: 16, color: ink.textMuted),
                                      const SizedBox(width: 6),
                                      Text(
                                        state._chosenDate == null
                                            ? dayLabel(preview.first.date)
                                            : dayLabel(state._chosenDate!),
                                        style: theme.textTheme.labelLarge,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Spacer(),
                              PressScale(
                                onTap: () => state._submit(state._typed.text),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: ink.lime,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Save ${taka(previewTotal)}',
                                    style: theme.textTheme.labelLarge
                                        ?.copyWith(color: ink.onLime),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
            if (suggestions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: K.s8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final s in suggestions)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: PressScale(
                            onTap: () {
                              state._typed.value = TextEditingValue(
                                text: '$s ',
                                selection: TextSelection.collapsed(
                                    offset: s.length + 1),
                              );
                              state.refresh();
                              state._focus.requestFocus();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: ink.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: ink.line),
                              ),
                              child: Text(s,
                                  style: theme.textTheme.labelMedium
                                      ?.copyWith(color: ink.text)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(K.s16, 6, 6, 6),
              decoration: BoxDecoration(
                color: ink.forest,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: ink.forest.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  AppIcon(Icons.auto_awesome, size: 22, color: ink.lime),
                  const SizedBox(width: K.s12),
                  Expanded(
                    child: TextField(
                      controller: state._typed,
                      focusNode: state._focus,
                      textInputAction: TextInputAction.send,
                      onSubmitted: state._submit,
                      onChanged: (_) => state.refresh(),
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(color: ink.onForest),
                      cursorColor: ink.lime,
                      decoration: InputDecoration(
                        hintText: state._busy
                            ? state._busyLabel
                            : 'Type in Bangla… cha 50, rickshaw 80',
                        hintStyle: theme.textTheme.bodyMedium?.copyWith(
                          color: ink.onForest.withValues(alpha: 0.55),
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: K.s8),
                  state._busy
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14),
                          child: ThinkingDots(),
                        )
                      : PressScale(
                          onTap: () => state._submit(state._typed.text),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: ink.lime,
                              shape: BoxShape.circle,
                            ),
                            child: AppIcon(Icons.arrow_upward,
                                size: 22, color: ink.onLime),
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
