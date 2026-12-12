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
import 'categories_page.dart';
import 'debts_page.dart';
import 'edit_page.dart';
import 'settings_page.dart';
import 'suggestions_page.dart';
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
  // v10 performance: only build a tab once it is first opened
  // (IndexedStack used to build all four pages at startup).
  final Set<int> _visited = {0};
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
        duration: DTMotion.tab,
        switchInCurve: DTMotion.pageCurve,
        switchOutCurve: K.exit,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0.03, 0.015),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: IndexedStack(
          key: ValueKey(_tab),
          index: _tab,
          children: [
            _Dashboard(store: store, onAdd: _openAdd),
            if (_visited.contains(1))
              DebtsPage(store: store)
            else
              const SizedBox.shrink(),
            if (_visited.contains(2))
              StatsPage(store: store, onAdd: _openAdd)
            else
              const SizedBox.shrink(),
            if (_visited.contains(3))
              SettingsPage(store: store)
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(K.s16, 0, K.s16, K.s12),
          decoration: BoxDecoration(
            color: ink.forest,
            borderRadius: BorderRadius.circular(DTRadius.xl),
            boxShadow: DTElevation.raised,
          ),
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
                        setState(() {
                          _tab = i;
                          _visited.add(i);
                        });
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
                              color: _tab == i
                                  ? ink.lime
                                  : DTColorTokens.transparent,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                            ),
                            alignment: Alignment.center,
                            child: SpringPop(
                              popped: _tab == i,
                              scale: 1.08,
                              child: AppIcon(
                                _tab == i ? tabs[i].active : tabs[i].icon,
                                size: 23,
                                color:
                                    _tab == i ? ink.onLime : ink.onForestMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tabs[i].label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color:
                                  _tab == i ? ink.onForest : ink.onForestMuted,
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

  /// Editable review-card drafts (signature motion 2: the card
  /// morphs out of the AI bar). Nothing is saved until Save here.
  final List<_Draft> _drafts = [];
  final List<TextEditingController> _retired = [];
  String _draftSignature = '';
  bool _reviewOpen = false;
  bool _aiExpanded = false;

  /// Gmail-style undo window: a swiped expense hides instantly but
  /// is only really deleted after 5s, so Undo always works.
  final Set<String> _pendingDeletes = {};
  final Map<String, Timer> _deleteTimers = {};

  Store get store => widget.store;

  void refresh() => setState(() {});
  void update(VoidCallback fn) => setState(fn);
  void chooseCategory(String id) => setState(() => _chosenCategory = id);

  void syncDrafts(String signature, List<ParsedEntry> entries) {
    if (signature == _draftSignature) return;
    _draftSignature = signature;
    for (final d in _drafts) {
      _retired.addAll([d.title, d.amount]);
    }
    _drafts
      ..clear()
      ..addAll([
        for (final e in entries)
          _Draft(
            title: TextEditingController(
                text: e.kind == EntryKind.debt ? (e.person ?? e.note) : e.note),
            amount: TextEditingController(
                text: e.amount == e.amount.roundToDouble()
                    ? '${e.amount.round()}'
                    : '${e.amount}'),
            categoryId: _chosenCategory ?? e.categoryId,
            wallet: e.wallet,
            date: _chosenDate ?? e.date,
            isIncome: e.isIncome,
            kind: e.kind,
            person: e.person,
            direction: e.direction,
            newCategoryLabel: e.newCategoryLabel,
            newCategoryIcon: e.newCategoryIcon,
            confidence: e.confidence,
            isTransfer: e.isTransfer,
            counterWallet: e.counterWallet,
          ),
      ]);
  }

  ParsedEntry? _entryFromDraft(_Draft d) {
    final amount =
        double.tryParse(d.amount.text.replaceAll(',', '').trim()) ?? 0;
    if (amount <= 0) return null;
    return ParsedEntry(
      kind: d.kind,
      amount: amount,
      categoryId: d.categoryId,
      newCategoryLabel: d.newCategoryLabel,
      newCategoryIcon: d.newCategoryIcon,
      note: d.kind == EntryKind.debt
          ? d.title.text.trim()
          : (d.title.text.trim().isEmpty ? 'Expense' : d.title.text.trim()),
      date: d.date,
      person: d.kind == EntryKind.debt ? d.title.text.trim() : d.person,
      direction: d.direction,
      wallet: d.wallet,
      isIncome: d.isIncome,
      isTransfer: d.isTransfer,
      counterWallet: d.counterWallet,
    );
  }

  /// Save ALL remaining review cards.
  Future<void> saveDrafts() async {
    final entries = <ParsedEntry>[];
    for (final d in _drafts) {
      final e = _entryFromDraft(d);
      if (e == null) {
        _snack('Amount ta thik kore dao — 0 er beshi hote hobe');
        return;
      }
      entries.add(e);
    }
    if (entries.isEmpty) return;
    _clearComposer();
    _focus.unfocus();
    await _saveLocalEntries(entries);
  }

  /// Save only ONE card; the rest stay open for review.
  Future<void> saveDraftAt(int index) async {
    if (index < 0 || index >= _drafts.length) return;
    final entry = _entryFromDraft(_drafts[index]);
    if (entry == null) {
      _snack('Amount ta thik kore dao — 0 er beshi hote hobe');
      return;
    }
    final draft = _drafts.removeAt(index);
    _retired.addAll([draft.title, draft.amount]);
    if (_drafts.isEmpty) {
      _clearComposer();
      _focus.unfocus();
    } else {
      setState(() => _reviewOpen = true);
    }
    await _saveLocalEntries([entry]);
  }

  void cancelDrafts() {
    _clearComposer();
    _focus.unfocus();
  }

  @override
  void dispose() {
    for (final d in _drafts) {
      d.title.dispose();
      d.amount.dispose();
    }
    for (final c in _retired) {
      c.dispose();
    }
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
    _flashTimer = Timer(DTMotion.flash, () {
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
                      size: DTIcon.md,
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
                  borderRadius: BorderRadius.circular(DTRadius.pill)),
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
                  borderRadius: BorderRadius.circular(DTRadius.pill)),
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
    _draftSignature = '';
    _drafts.clear();
    setState(() {
      _chosenCategory = null;
      _chosenDate = null;
      _reviewOpen = false;
      _aiExpanded = false;
    });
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

    if (!isCommand) {
      final preview = parseLocallyAll(text);
      if (preview.isNotEmpty) {
        // Visible, editable review card BEFORE anything is saved.
        syncDrafts(text, preview);
        setState(() {
          _reviewOpen = true;
          _aiExpanded = true;
        });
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
        syncDrafts(text, entries);
        setState(() {
          _reviewOpen = true;
          _aiExpanded = true;
        });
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

    final addActions =
        result.actions.where((a) => a.type == 'add_entries').toList();
    if (!isCommand &&
        addActions.isNotEmpty &&
        result.actions.length == addActions.length) {
      final entries = [
        for (final a in addActions) ...entriesFromAiAction(a),
      ];
      if (entries.isNotEmpty) {
        syncDrafts('ai:$text', entries);
        setState(() {
          _reviewOpen = true;
          _aiExpanded = true;
        });
        return;
      }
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
                  borderRadius: BorderRadius.circular(DTRadius.pill)),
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
          body: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: ListView(
                  // Generous bottom padding so the calendar and
                  // day entries scroll fully clear of the round
                  // AI button + bottom nav (no blank cut-off).
                  padding: const EdgeInsets.only(bottom: 140),
                  children: [
                    // Header
                    FadeUp(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.margin, K.s16, K.margin, 0),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: ink.lime,
                                borderRadius:
                                    BorderRadius.circular(DTRadius.md),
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
                                child: AppIcon(Icons.add,
                                    size: DTIcon.lg, color: ink.lime),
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
                        margin: const EdgeInsets.fromLTRB(
                            K.margin, K.s20, K.margin, 0),
                        padding: const EdgeInsets.all(K.s24),
                        decoration: BoxDecoration(
                          color: ink.forest,
                          borderRadius: BorderRadius.circular(DTRadius.lg),
                          boxShadow: DTElevation.hero,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: ink.lime,
                                        borderRadius: BorderRadius.circular(
                                            DTRadius.pill),
                                      ),
                                      child: Text(
                                        budget > 0
                                            ? 'LEFT TO SPEND'
                                            : 'SPENT THIS MONTH',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: ink.onLime,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: DTSpacing.sm),
                                const NewBadge(),
                                const Spacer(),
                                Text(
                                  '${now.day}/${daysInMonth}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                      color:
                                          ink.onForest.withValues(alpha: 0.7)),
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
                                  ? '${taka(store.monthSpent)} spent${store.monthIncome > 0 ? ' · +${taka(store.monthIncome)} income' : ''} of ${taka(budget)} · $daysLeft days left'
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
                                    label: 'Today',
                                    value: taka(store.todayTotal)),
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
                                          color: ink.onForest
                                              .withValues(alpha: 0.35)),
                                      borderRadius:
                                          BorderRadius.circular(DTRadius.pill),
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
                    // Sahu's river note — one quiet line, my way.
                    FadeUp(
                      index: 2,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.margin, K.s16, K.margin, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppIcon(Icons.auto_stories_outlined,
                                size: DTIcon.md, color: ink.lime),
                            const SizedBox(width: K.s8),
                            Expanded(
                              child: Text(
                                store.recoveryPlan ??
                                    (safe != null && store.todayTotal <= safe
                                        ? 'Today is inside your safe line.'
                                        : 'Type it like you say it — cha 20, rickshaw ৬০.'),
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(fontStyle: FontStyle.italic),
                              ),
                            ),
                            const SizedBox(width: K.s8),
                            const NewBadge(),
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
                                            color:
                                                store.categoryById(e.key).ink,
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
                    FadeUp(
                      index: 3,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.margin, K.s16, K.margin, 0),
                        child: PressScale(
                          onTap: () => Navigator.of(context).push(
                            KPageRoute(
                                builder: (_) => CategoriesPage(store: store)),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: K.s16, vertical: 13),
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                              border: Border.all(color: ink.line),
                            ),
                            child: Row(
                              children: [
                                AppIcon(Icons.category_outlined,
                                    size: DTIcon.md, color: ink.text),
                                const SizedBox(width: K.s8),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text('Categories',
                                            style: theme.textTheme.titleMedium,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                      const SizedBox(width: DTSpacing.sm),
                                      const NewBadge(),
                                    ],
                                  ),
                                ),
                                AppIcon(Icons.chevron_right,
                                    size: DTIcon.md, color: ink.textMuted),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    FadeUp(
                      index: 3,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.margin, K.s12, K.margin, 0),
                        child: PressScale(
                          onTap: () => Navigator.of(context).push(
                            KPageRoute(
                                builder: (_) => SuggestionsPage(store: store)),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: K.s16, vertical: 13),
                            decoration: BoxDecoration(
                              color: ink.forest,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                            ),
                            child: Row(
                              children: [
                                Pulse(
                                  child: AppIcon(Icons.auto_awesome,
                                      size: DTIcon.md, color: ink.lime),
                                ),
                                const SizedBox(width: K.s8),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text('AI Suggestions',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(color: ink.onForest),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                      const SizedBox(width: DTSpacing.sm),
                                      const NewBadge(),
                                    ],
                                  ),
                                ),
                                AppIcon(Icons.chevron_right,
                                    size: DTIcon.md, color: ink.onForest),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Wallets — Bangladesh wallets
                    FadeUp(
                      index: 3,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.margin, K.s20, K.margin, 0),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final w in ['All', 'Cash', 'bKash', 'Bank'])
                                Padding(
                                  padding: const EdgeInsets.only(
                                      right: DTSpacing.sm),
                                  child: PressScale(
                                    onTap: () {
                                      tapHaptic();
                                      setState(() => _wallet = w);
                                    },
                                    child: AnimatedContainer(
                                      duration: K.fast,
                                      curve: K.spring,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: DTSpacing.lg,
                                          vertical: 10),
                                      decoration: BoxDecoration(
                                        color: _wallet == w
                                            ? ink.forest
                                            : ink.surface,
                                        borderRadius: BorderRadius.circular(
                                            DTRadius.pill),
                                        border: Border.all(color: ink.line),
                                      ),
                                      child: Text(
                                        w == 'All'
                                            ? 'All wallets'
                                            : '$w · ${taka(walletTotals[w] ?? 0)}',
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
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
                              margin: const EdgeInsets.symmetric(
                                  horizontal: K.margin),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: K.s16, vertical: K.s8),
                              decoration: BoxDecoration(
                                color: ink.surface,
                                borderRadius: BorderRadius.circular(K.r24),
                              ),
                              child: Column(
                                children: [
                                  for (var i = 0; i < feed.length; i++) ...[
                                    if (i > 0)
                                      Divider(height: 1, color: ink.line),
                                    Dismissible(
                                      key: ValueKey(feed[i].id),
                                      direction: DismissDirection.endToStart,
                                      background: Container(
                                        color: ink.danger,
                                        alignment: Alignment.centerRight,
                                        padding:
                                            const EdgeInsets.only(right: K.s16),
                                        child: AppIcon(Icons.delete_outline,
                                            size: 22, color: ink.onHero),
                                      ),
                                      onDismissed: (_) =>
                                          _deleteWithUndo(feed[i]),
                                      child: ExpenseRow(
                                        expense: feed[i],
                                        category: store
                                            .categoryById(feed[i].categoryId),
                                        onTap: () => Navigator.of(context).push(
                                          KPageRoute(
                                            builder: (_) => EditPage(
                                                store: store,
                                                existing: feed[i]),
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
                          const SectionHeader('Calendar', isNew: true),
                          Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: K.margin),
                            padding: const EdgeInsets.all(K.s16),
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius: BorderRadius.circular(K.r24),
                            ),
                            child: CalendarMonth(
                              month: _calMonth,
                              dayTotals: _calDayTotals,
                              selected: _calSelectedDay,
                              onMonthChanged: (m) =>
                                  setState(() => _calMonth = m),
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
                          // Selected day's entries — real content
                          // below the calendar, never blank space.
                          Builder(builder: (context) {
                            final dayEntries = visible
                                .where((e) =>
                                    e.date.year == _calSelectedDay.year &&
                                    e.date.month == _calSelectedDay.month &&
                                    e.date.day == _calSelectedDay.day)
                                .toList();
                            if (dayEntries.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    K.margin, K.s12, K.margin, 0),
                                child: Text(
                                  'No entries on this day.',
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(color: ink.textMuted),
                                ),
                              );
                            }
                            return Container(
                              margin: const EdgeInsets.fromLTRB(
                                  K.margin, K.s12, K.margin, 0),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: K.s16, vertical: K.s8),
                              decoration: BoxDecoration(
                                color: ink.surface,
                                borderRadius: BorderRadius.circular(K.r24),
                                border: Border.all(color: ink.line),
                              ),
                              child: Column(
                                children: [
                                  for (var i = 0;
                                      i < dayEntries.length;
                                      i++) ...[
                                    if (i > 0)
                                      Divider(height: 1, color: ink.line),
                                    ExpenseRow(
                                      expense: dayEntries[i],
                                      category: store.categoryById(
                                          dayEntries[i].categoryId),
                                      onTap: () => Navigator.of(context).push(
                                        KPageRoute(
                                          builder: (_) => EditPage(
                                              store: store,
                                              existing: dayEntries[i]),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: ink.onForest.withValues(alpha: 0.65))),
          const SizedBox(height: 3),
          // One line, tabular, shrink-to-fit: ৳36,220 never wraps
          // and all three stats share one baseline.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: ink.onForest, fontFeatures: K.tnum)),
          ),
        ],
      ),
    );
  }
}

/// One editable review-card row.
class _Draft {
  final TextEditingController title;
  final TextEditingController amount;
  String categoryId;
  String wallet;
  DateTime date;
  bool isIncome;
  final EntryKind kind;
  final String? person;
  final DebtDirection? direction;
  final String? newCategoryLabel;
  final String? newCategoryIcon;
  final double confidence;
  final bool isTransfer;
  final String? counterWallet;
  _Draft({
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.wallet,
    required this.date,
    required this.isIncome,
    required this.kind,
    this.person,
    this.direction,
    this.newCategoryLabel,
    this.newCategoryIcon,
    this.confidence = 0.9,
    this.isTransfer = false,
    this.counterWallet,
  });
  double get value =>
      double.tryParse(amount.text.replaceAll(',', '').trim()) ?? 0;
}

/// Signature motion 2 — the AI review card morphs out of the AI
/// bar: it grows from the bar's shape on the soft spring, fields
/// stagger in, and everything (title, amount, category, wallet,
/// date, expense/income) is editable BEFORE Save. Cancel discards.
/// The card lifts above the keyboard so it is always visible.
class _AiBar extends StatelessWidget {
  final _DashboardState state;
  final InkTone ink;
  final ThemeData theme;
  const _AiBar({required this.state, required this.ink, required this.theme});

  void _open() {
    state.update(() => state._aiExpanded = true);
    state._focus.requestFocus();
  }

  void _close() {
    state._focus.unfocus();
    state.update(() => state._aiExpanded = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = state.store;
    final text = state._typed.text.trim();
    final drafts = state._drafts;
    // v10 (Salman): while typing, NO review cards show. Cards
    // appear only after the OK/send side button is clicked
    // (_submit sets _reviewOpen), never live while typing.
    final showCard = drafts.isNotEmpty && state._reviewOpen;
    final draftTotal = drafts.fold<double>(0, (s, d) => s + d.value);
    final suggestions = text.isEmpty
        ? (store.recentNotes.isNotEmpty
            ? store.recentNotes.take(4).toList()
            : const ['cha 50', 'rickshaw 80', 'salary 20000 pelam'])
        : const <String>[];
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    final expanded = state._aiExpanded;

    return Padding(
      // Lift above the keyboard: box + review card always visible.
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(K.s12, K.s8, K.s12, K.s8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (state._flashVisible)
                Padding(
                  padding: const EdgeInsets.only(bottom: K.s8, right: K.s8),
                  child: SpringPop(
                    key: ValueKey(state._flashCount),
                    popped: true,
                    scale: 1.0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: DTSpacing.md, vertical: 6),
                      decoration: BoxDecoration(
                        color: ink.lime,
                        borderRadius: BorderRadius.circular(DTRadius.pill),
                      ),
                      child: Text('Saved ✓',
                          style: theme.textTheme.labelLarge
                              ?.copyWith(color: ink.onLime)),
                    ),
                  ),
                ),
              AnimatedSize(
                duration: DTMotion.entrance,
                curve: DTMotion.pageCurve,
                alignment: Alignment.bottomCenter,
                child: !(expanded && showCard)
                    ? const SizedBox.shrink()
                    : _reviewCard(context, drafts, draftTotal),
              ),
              // v9.1 (Salman): round floating AI button; click morphs
              // it open into a completely redesigned text expand box,
              // growing upward from the button's corner.
              AnimatedSize(
                duration: DTMotion.entrance,
                curve: DTMotion.pageCurve,
                alignment: Alignment.bottomRight,
                child: AnimatedSwitcher(
                  duration: DTMotion.medium,
                  switchInCurve: DTMotion.pageCurve,
                  switchOutCurve: K.exit,
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: Tween(begin: 0.82, end: 1.0).animate(animation),
                    alignment: Alignment.bottomRight,
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: expanded
                      ? _expandedBox(context, suggestions, text)
                      : _roundButton(context, text, drafts.isNotEmpty),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Collapsed: one round floating AI button above the bottom nav.
  Widget _roundButton(BuildContext context, String text, bool hasDraft) {
    return Semantics(
      button: true,
      label: 'Open Khoroch AI',
      child: Stack(
        key: const ValueKey('ai-round-button-wrap'),
        clipBehavior: Clip.none,
        children: [
          PressScale(
            key: const ValueKey('ai-round-button'),
            onTap: _open,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: ink.forest,
                shape: BoxShape.circle,
                border: Border.all(color: ink.lime, width: 1.6),
                boxShadow: DTElevation.hero,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Pulse(
                    child:
                        AppIcon(Icons.auto_awesome, size: 24, color: ink.lime),
                  ),
                  Text(
                    'AI',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: ink.onForest,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(top: -7, right: -5, child: NewBadge()),
          if (text.isNotEmpty || hasDraft)
            Positioned(
              bottom: 2,
              right: 2,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: ink.lime,
                  shape: BoxShape.circle,
                  border: Border.all(color: ink.bg, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Expanded: brand-new text box (v9.1). Header + close, big
  /// multiline field growing upward, example chips, footer with
  /// round send button in thumb reach. Close collapses back to
  /// the round button, keeping the typed text/draft.
  Widget _expandedBox(
      BuildContext context, List<String> suggestions, String text) {
    return Container(
      key: const ValueKey('ai-expand-box'),
      width: double.infinity,
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: ink.surfaceRaised,
        borderRadius: BorderRadius.circular(DTRadius.xl + DTSpacing.xs),
        border: Border.all(color: ink.borderStrong),
        boxShadow: DTElevation.raised,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: ink.limeSoft,
                  shape: BoxShape.circle,
                ),
                child: AppIcon(Icons.auto_awesome,
                    size: DTIcon.md, color: ink.lime),
              ),
              const SizedBox(width: K.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Khoroch AI', style: theme.textTheme.titleMedium),
                        const SizedBox(width: DTSpacing.sm),
                        const NewBadge(),
                      ],
                    ),
                    Text('Type it like you say it',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              PressScale(
                key: const ValueKey('ai-close-button'),
                onTap: _close,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: ink.surface2,
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon(Icons.keyboard_arrow_down,
                      size: DTIcon.lg, color: ink.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: K.s12),
          TextField(
            controller: state._typed,
            focusNode: state._focus,
            // Multiline, growing UPWARD: full line always visible,
            // never hidden sideways.
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            minLines: 2,
            maxLines: 6,
            onChanged: (_) => state.update(() => state._reviewOpen = false),
            style: theme.textTheme.bodyLarge?.copyWith(color: ink.text),
            cursorColor: ink.lime,
            decoration: InputDecoration(
              hintText: state._busy
                  ? state._busyLabel
                  : 'Type in Bangla… cha 50, rickshaw 80',
              hintStyle:
                  theme.textTheme.bodyMedium?.copyWith(color: ink.textFaint),
              filled: true,
              fillColor: ink.surface2,
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(DTRadius.lg - DTSpacing.xxs),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(DTRadius.lg - DTSpacing.xxs),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(DTRadius.lg - DTSpacing.xxs),
                borderSide: BorderSide(color: ink.lime, width: 1.6),
              ),
              contentPadding: const EdgeInsets.all(K.s16),
            ),
          ),
          if (suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: DTSpacing.md),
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
                              selection:
                                  TextSelection.collapsed(offset: s.length + 1),
                            );
                            state.refresh();
                            state._focus.requestFocus();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: DTSpacing.md, vertical: 7),
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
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
          const SizedBox(height: K.s12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bangla · Banglish · English\nTap OK — then review before saving',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: ink.textMuted),
                ),
              ),
              state._busy
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: ThinkingDots(),
                    )
                  : PressScale(
                      key: const ValueKey('ai-send-button'),
                      onTap: () => state._submit(state._typed.text),
                      child: AnimatedContainer(
                        duration: K.fast,
                        curve: K.spring,
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: text.isEmpty ? ink.surface2 : ink.lime,
                          shape: BoxShape.circle,
                        ),
                        child: AppIcon(Icons.arrow_upward,
                            size: 24,
                            color: text.isEmpty ? ink.textFaint : ink.onLime),
                      ),
                    ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reviewCard(
      BuildContext context, List<_Draft> drafts, double draftTotal) {
    final store = state.store;
    return Container(
      key: const ValueKey('ai-review-card'),
      margin: const EdgeInsets.only(bottom: K.s8),
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.52),
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(K.r32),
        border: Border.all(color: ink.line),
        boxShadow: DTElevation.raised,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeUp(
              child: Row(
                children: [
                  AppIcon(Icons.auto_awesome,
                      size: DTIcon.sm, color: ink.textMuted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'AI bujhse — edit kore Save dao',
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  const NewBadge(),
                ],
              ),
            ),
            const SizedBox(height: DTSpacing.xs),
            Text('Nothing is saved until you tap Save.',
                style: theme.textTheme.bodySmall),
            for (var i = 0; i < drafts.length; i++)
              FadeUp(
                index: i + 1,
                child: Container(
                  margin: const EdgeInsets.only(top: K.s16),
                  padding: const EdgeInsets.fromLTRB(K.s16, 0, K.s16, K.s16),
                  decoration: BoxDecoration(
                    color: ink.surface2.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(DTRadius.lg),
                    border: Border.all(color: ink.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _draftFields(context, drafts[i]),
                      const SizedBox(height: K.s16),
                      PressScale(
                        key: ValueKey('ai-save-one-$i'),
                        onTap: () => state.saveDraftAt(i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: ink.primary,
                            borderRadius: BorderRadius.circular(DTRadius.pill),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            drafts[i].isIncome
                                ? 'Save income ${taka(drafts[i].value)}'
                                : 'Save ${taka(drafts[i].value)}',
                            style: theme.textTheme.labelLarge
                                ?.copyWith(color: ink.onPrimary),
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: K.s16),
            Row(
              children: [
                PressScale(
                  onTap: state.cancelDrafts,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 13),
                    decoration: BoxDecoration(
                      border: Border.all(color: ink.line),
                      borderRadius: BorderRadius.circular(DTRadius.pill),
                    ),
                    child: Text('Cancel',
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: ink.textMuted)),
                  ),
                ),
                const SizedBox(width: K.s12),
                Expanded(
                  child: PressScale(
                    key: const ValueKey('ai-save-all'),
                    onTap: state.saveDrafts,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        color: ink.lime,
                        borderRadius: BorderRadius.circular(DTRadius.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Save all ${taka(draftTotal)}',
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: ink.onLime),
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Keep store referenced for category chips rebuilds.
            if (store.categories.isEmpty) const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }

  Widget _draftFields(BuildContext context, _Draft d) {
    final store = state.store;
    final isDebt = d.kind == EntryKind.debt;
    return Padding(
      padding: const EdgeInsets.only(top: K.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (d.confidence < 0.7 || d.isTransfer)
            Padding(
              padding: const EdgeInsets.only(bottom: DTSpacing.sm),
              child: Text(
                d.isTransfer
                    ? 'Transfer ${d.wallet} → ${d.counterWallet ?? 'Cash'} · not counted as spending'
                    : 'Check this one — AI is not fully sure',
                style:
                    theme.textTheme.labelMedium?.copyWith(color: ink.warning),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isDebt ? 'Person' : 'Title',
                        style: theme.textTheme.labelLarge),
                    const SizedBox(height: DTSpacing.sm),
                    TextField(
                      controller: d.title,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(hintText: 'e.g. Cha'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: K.s12),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Amount (৳)', style: theme.textTheme.labelLarge),
                    const SizedBox(height: DTSpacing.sm),
                    TextField(
                      controller: d.amount,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => state.refresh(),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontFeatures: K.tnum),
                      decoration: const InputDecoration(hintText: '50'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!isDebt) ...[
            const SizedBox(height: DTSpacing.xl),
            Segmented<bool>(
              options: const [
                (value: false, label: 'Expense'),
                (value: true, label: 'Income'),
              ],
              selected: d.isIncome,
              onChanged: (v) => state.update(() => d.isIncome = v),
            ),
            const SizedBox(height: DTSpacing.xl),
            Text('Category', style: theme.textTheme.labelLarge),
            const SizedBox(height: DTSpacing.sm),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final c in store.categories)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: PressScale(
                        onTap: () => state.update(() => d.categoryId = c.id),
                        child: AnimatedContainer(
                          duration: K.fast,
                          curve: K.spring,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: d.categoryId == c.id
                                ? ink.forest
                                : ink.surface2,
                            borderRadius: BorderRadius.circular(DTRadius.pill),
                          ),
                          child: Text(
                            c.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontSize: DTFontSize.bodySm,
                              color: d.categoryId == c.id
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
            const SizedBox(height: DTSpacing.xl),
            Text('Wallet', style: theme.textTheme.labelLarge),
            const SizedBox(height: DTSpacing.sm),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final w in walletOptions)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: PressScale(
                        onTap: () => state.update(() => d.wallet = w),
                        child: AnimatedContainer(
                          duration: K.fast,
                          curve: K.spring,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: d.wallet == w ? ink.forest : ink.surface2,
                            borderRadius: BorderRadius.circular(DTRadius.pill),
                          ),
                          child: Text(
                            w,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontSize: DTFontSize.bodySm,
                              color: d.wallet == w ? ink.onForest : ink.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: DTSpacing.xl),
          PressScale(
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: d.date,
                firstDate: DateTime(2020),
                lastDate: now.add(const Duration(days: 365)),
              );
              if (picked != null) state.update(() => d.date = picked);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: ink.surface2,
                borderRadius: BorderRadius.circular(DTRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(Icons.calendar_month_outlined,
                      size: 17, color: ink.textMuted),
                  const SizedBox(width: 6),
                  Text(dayLabel(d.date), style: theme.textTheme.labelLarge),
                  const SizedBox(width: 6),
                  Text('Edit date', style: theme.textTheme.labelMedium),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
