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
/// Home / Debts / Insights / Categories (Settings floats
/// beside the AI button). The typed-AI bar lives on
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
    // v10.2: one custom matching icon family for the menu.
    const tabs = <({KIconKind icon, String label})>[
      (icon: KIconKind.home, label: 'Home'),
      (icon: KIconKind.debts, label: 'Debts'),
      (icon: KIconKind.insights, label: 'Insights'),
      (icon: KIconKind.categories, label: 'Categories'),
    ];
    // v10.1 (Salman): menu floats OVER the screen — it must not
    // reserve/block view space. Content scrolls underneath it.
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: DTMotion.tab,
              switchInCurve: DTMotion.pageCurve,
              switchOutCurve: K.exit,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0.05, 0.03),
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
                    CategoriesPage(store: store)
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),
          ),
          // v10.2 (Salman): super-minimal floating menu — compact
          // centred pill, icons ONLY (no labels; home / people /
          // chart / grid read instantly), no shadow, floats over
          // content without blocking it.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Center(
                child: Container(
                  key: const ValueKey('floating-menu'),
                  margin: const EdgeInsets.only(bottom: K.s16),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: ink.forest,
                    borderRadius: DTShape.segmentedTrack,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < tabs.length; i++)
                        Semantics(
                          button: true,
                          label: tabs[i].label,
                          selected: _tab == i,
                          child: PressScale(
                            onTap: () {
                              if (i == _tab) return;
                              tapHaptic();
                              setState(() {
                                _tab = i;
                                _visited.add(i);
                              });
                            },
                            child: AnimatedContainer(
                              duration: DTMotion.medium,
                              curve: Curves.easeOutCubic,
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: _tab == i
                                    ? ink.lime
                                    : DTColorTokens.transparent,
                                // Squircle-leaf active indicator
                                // (v10.2.2 geometric play).
                                borderRadius: DTShape.squircle(52),
                              ),
                              alignment: Alignment.center,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KIcon(
                                    tabs[i].icon,
                                    size: 24,
                                    color: _tab == i
                                        ? ink.onLime
                                        : ink.onForestMuted,
                                  ),
                                  const SizedBox(height: 2),
                                  AnimatedOpacity(
                                    duration: DTMotion.fast,
                                    opacity: _tab == i ? 1 : 0,
                                    child:
                                        DiamondDot(size: 5, color: ink.onLime),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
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

  /// Preserved AI-box state (Salman v10.2.2): OK shows review
  /// cards ONLY; back returns to the AI box exactly as it was —
  /// typed text + cursor live in [_typed], scroll offset and
  /// selection are remembered here before switching to cards.
  final ScrollController _aiScroll = ScrollController();
  double _savedAiScroll = 0;
  TextSelection? _savedAiSelection;

  /// Typing-feedback tick: every keystroke bumps this, restarting
  /// the AI-mark pulse so typing visibly animates.
  int _typeTick = 0;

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
        _snack('Enter a valid amount above 0');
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
      _snack('Enter a valid amount above 0');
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

  /// Remember the AI box exactly as it is, then show ONLY the
  /// review cards (AI input hidden). Drafts stay editable;
  /// nothing auto-saves.
  void _showReview() {
    _savedAiSelection = _typed.selection;
    if (_aiScroll.hasClients) _savedAiScroll = _aiScroll.offset;
    _focus.unfocus();
    setState(() {
      _reviewOpen = true;
      _aiExpanded = true;
    });
  }

  /// Back from review cards: AI box returns exactly as it was —
  /// same text, cursor/selection, scroll, expanded, keyboard back.
  /// Card edits are kept too (same text re-OKs to the same drafts).
  void backToAiBox() {
    setState(() {
      _reviewOpen = false;
      _aiExpanded = true;
    });
    final sel = _savedAiSelection;
    if (sel != null && sel.isValid) _typed.selection = sel;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focus.requestFocus();
      if (_aiScroll.hasClients && _savedAiScroll > 0) {
        _aiScroll.jumpTo(
            _savedAiScroll.clamp(0, _aiScroll.position.maxScrollExtent));
      }
    });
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
    _aiScroll.dispose();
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
              shape: const RoundedRectangleBorder(borderRadius: DTShape.button),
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
              shape: const RoundedRectangleBorder(borderRadius: DTShape.button),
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
    _savedAiScroll = 0;
    _savedAiSelection = null;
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
        _showReview();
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
        _showReview();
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
        _showReview();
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
              shape: const RoundedRectangleBorder(borderRadius: DTShape.button),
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
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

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

        // v10.1: AI button floats over full-screen content;
        // no reserved bottom bar, no blank block. End padding
        // only lets the last item scroll just clear of the
        // floating menu.
        final reviewShowing = _reviewOpen && _drafts.isNotEmpty;
        return PopScope(
          canPop: !reviewShowing && !_aiExpanded,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (reviewShowing) {
              // Back from cards: AI box, exactly as it was.
              backToAiBox();
            } else if (_aiExpanded) {
              _focus.unfocus();
              setState(() => _aiExpanded = false);
            }
          },
          child: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 156),
                  children: [
                    // Home header (Salman v10.2.2): KHOROCH
                    // wordmark left, profile picture right, same
                    // row and same height (46) — wordmark
                    // letterforms stretched wide so it spans much
                    // of the screen. Greeting below, a bit lower
                    // with breathing space, huge typography.
                    FadeUp(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.margin, K.s24, K.margin, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 46,
                                    child: FittedBox(
                                      // Fill = wide stretched
                                      // letterforms, height locked
                                      // to the profile picture.
                                      fit: BoxFit.fill,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'KHOROCH',
                                        key: const ValueKey('home-wordmark'),
                                        style: DTTypography.display(ink.text,
                                                size: 46)
                                            .copyWith(letterSpacing: 4),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: K.s12),
                                DiamondDot(size: 7, color: ink.lime),
                                const SizedBox(width: K.s12),
                                // Tap profile picture -> Settings
                                // (Salman v10.2.1).
                                Semantics(
                                  button: true,
                                  label: 'Open settings',
                                  child: PressScale(
                                    key: const ValueKey(
                                        'profile-avatar-settings'),
                                    onTap: () => Navigator.of(context).push(
                                      KPageRoute(
                                          builder: (_) =>
                                              SettingsPage(store: store)),
                                    ),
                                    child: ProfileAvatar(
                                        base64: store.profilePicBase64,
                                        name: store.userName),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: K.s32),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${greetingFor(now)},\n${store.userName}',
                                key: const ValueKey('home-greeting'),
                                style: DTTypography.display(ink.text, size: 58),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Verdict card is BACK (v10.2): espresso, edge to
                    // edge (no side spacing), bottom edge angled —
                    // left lower, right higher. Geometric, modern.
                    FadeUp(
                      index: 1,
                      child: Padding(
                        padding: const EdgeInsets.only(top: K.s32),
                        child: ClipPath(
                          key: const ValueKey('hero-angled-card'),
                          clipper: const _AngledCardClipper(),
                          child: Container(
                            width: double.infinity,
                            color: ink.forest,
                            padding: const EdgeInsets.fromLTRB(
                                K.margin, K.s32, K.margin, 64),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          budget > 0
                                              ? 'LEFT TO SPEND'
                                              : 'SPENT THIS MONTH',
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: ink.lime,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.6,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: DTSpacing.sm),
                                    NewBadge('home-hero'),
                                    const Spacer(),
                                    Text(
                                      '${now.day}/${daysInMonth}',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(color: ink.onForestMuted),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: K.s16),
                                PressScale(
                                  onTap: _setBudgetDialog,
                                  child: AnimatedTaka(
                                    value: budget > 0 ? left : store.monthTotal,
                                    style: theme.textTheme.displayLarge
                                        ?.copyWith(color: ink.onForest),
                                  ),
                                ),
                                const SizedBox(height: K.s24),
                                ProgressTrack(
                                  value: budget > 0
                                      ? budgetPercent(store.monthTotal, budget)
                                      : 0,
                                  fill: ink.lime,
                                  track: ink.onForest.withValues(alpha: 0.16),
                                  height: 10,
                                ),
                                const SizedBox(height: K.s20),
                                Row(
                                  children: [
                                    _HeroStat(
                                        label: 'Today',
                                        value: taka(store.todayTotal)),
                                    _HeroStat(
                                      label: 'Safe to use',
                                      value: safe == null ? '—' : taka(safe),
                                    ),
                                  ],
                                ),
                                if (store.recoveryPlan != null) ...[
                                  const SizedBox(height: K.s16),
                                  Text(
                                    store.recoveryPlan!,
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(color: ink.onForestMuted),
                                  ),
                                ],
                              ],
                            ),
                          ),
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
                            ],
                          ),
                        ),
                      ),
                    FadeUp(
                      index: 3,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.margin, K.s20, K.margin, 0),
                        child: PressScale(
                          onTap: () {
                            SeenNew.instance.dismiss('home-suggestions');
                            Navigator.of(context).push(
                              KPageRoute(
                                  builder: (_) =>
                                      SuggestionsPage(store: store)),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: K.s16, vertical: 13),
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius: DTShape.button,
                            ),
                            child: Row(
                              children: [
                                Pulse(
                                  child: AiMark(size: 24, color: ink.lime),
                                ),
                                const SizedBox(width: K.s8),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text('AI Suggestions',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(color: ink.text),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                      const SizedBox(width: DTSpacing.sm),
                                      NewBadge('home-suggestions'),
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
                                      curve: Curves.easeOutCubic,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: DTSpacing.lg,
                                          vertical: 10),
                                      decoration: BoxDecoration(
                                        color: _wallet == w
                                            ? ink.forest
                                            : ink.surface,
                                        borderRadius: DTShape.chip,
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
                                borderRadius:
                                    BorderRadius.circular(DTRadius.xl),
                              ),
                              child: Column(
                                children: [
                                  for (var i = 0; i < feed.length; i++) ...[
                                    if (i > 0) SizedBox(height: DTSpacing.sm),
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
                          const SectionHeader('Calendar',
                              isNew: true, newId: 'calendar'),
                          Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: K.margin),
                            padding: const EdgeInsets.all(K.s16),
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius: BorderRadius.circular(DTRadius.xl),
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
                                borderRadius:
                                    BorderRadius.circular(DTRadius.xl),
                                boxShadow: DTElevation.card,
                              ),
                              child: Column(
                                children: [
                                  for (var i = 0;
                                      i < dayEntries.length;
                                      i++) ...[
                                    if (i > 0) SizedBox(height: DTSpacing.sm),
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
              _AiBar(state: this, ink: ink, theme: theme),
            ],
          ),
        );
      },
    );
  }
}

/// Angled hero card: bottom edge slants — left side lower,
/// right side higher (Salman v10.2). v10.2.2: this hero is the
/// ONLY angled box in the app; every other card went back to a
/// clean rectangular rounded shape (aka-baka everywhere looked
/// bad, Salman).
class _AngledCardClipper extends CustomClipper<Path> {
  const _AngledCardClipper();
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height - 34)
    ..lineTo(0, size.height)
    ..close();
  @override
  bool shouldReclip(_AngledCardClipper old) => false;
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
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(label,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: ink.onForestMuted)),
          ),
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
    SeenNew.instance.dismiss('ai-button');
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
    // appear only after the OK/send side button is clicked,
    // never live while typing. v10.2.2: after OK the cards show
    // ONLY — the AI input box is hidden until back is pressed,
    // which restores it exactly as it was (see backToAiBox).
    final showCard = drafts.isNotEmpty && state._reviewOpen;
    final draftTotal = drafts.fold<double>(0, (s, d) => s + d.value);
    final suggestions = text.isEmpty
        ? (store.recentNotes.isNotEmpty
            ? store.recentNotes.take(4).toList()
            : const ['cha 50', 'rickshaw 80', 'salary 20000 pelam'])
        : const <String>[];
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    final expanded = state._aiExpanded;

    // Floating window (Salman v10.2.2): almost full screen
    // width (10px side margins), floating above the keyboard,
    // large writing area. Reserves no layout space in the page.
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final bottom = keyboard > 0 ? keyboard + 10 : 88 + safeBottom;
    // Tall writing area, capped so the window never runs off
    // the top above the keyboard.
    final avail = MediaQuery.of(context).size.height - keyboard - bottom;
    final fieldLines = ((avail - 235) / 24).floor().clamp(3, 8);
    return Positioned(
      left: 10,
      right: 10,
      bottom: bottom,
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
                    borderRadius: DTShape.badge,
                  ),
                  child: Text('Saved ✓',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: ink.onLime)),
                ),
              ),
            ),
          // v9.1 (Salman): round floating AI button; click morphs
          // it open into a completely redesigned text expand box,
          // growing upward from the button's corner.
          // v10.2: buttery morph — one easeOutCubic, anchored at
          // the button corner, fade only in the first half so
          // content never looks broken mid-expand/close.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            reverseDuration: const Duration(milliseconds: 340),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.bottomRight,
              clipBehavior: Clip.none,
              children: [...previous, if (current != null) current],
            ),
            transitionBuilder: (child, animation) {
              final fade = CurvedAnimation(
                parent: animation,
                curve: const Interval(0, 0.55, curve: Curves.easeOut),
              );
              final curved = CurvedAnimation(
                  parent: animation, curve: Curves.easeOutCubic);
              return SlideTransition(
                position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
                    .animate(curved),
                child: ScaleTransition(
                  scale: Tween(begin: 0.96, end: 1.0).animate(curved),
                  alignment: Alignment.bottomCenter,
                  child: FadeTransition(opacity: fade, child: child),
                ),
              );
            },
            // Three states, smooth both ways: collapsed pair ->
            // AI writing box -> review cards ONLY (box hidden).
            // Back from cards returns to the box as it was.
            child: (expanded && showCard)
                ? _reviewCard(context, drafts, draftTotal)
                : expanded
                    ? _expandedBox(context, suggestions, text, fieldLines)
                    : _roundButton(context, text, drafts.isNotEmpty),
          ),
        ],
      ),
    );
  }

  /// Collapsed: one round floating AI button above the bottom nav.
  Widget _roundButton(BuildContext context, String text, bool hasDraft) {
    // v10.2.1 (Salman): smaller AI button, PLUS pashapashi
    // (side by side) for manual expense/income add — both
    // float over the content. Settings lives on the avatar.
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Semantics(
          button: true,
          label: 'Add expense or income manually',
          child: Floaty(
            phase: 0.5,
            child: PressScale(
              key: const ValueKey('plus-floating-button'),
              onTap: state.widget.onAdd,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: ink.surface,
                  shape: BoxShape.circle,
                  // v10.2: no shadow on floating buttons.
                ),
                child: Center(
                  child: KIcon(KIconKind.plus, size: 24, color: ink.text),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Floaty(
          child: Semantics(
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
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: ink.forest,
                      // Circle + squircle pair (v10.2.2 shape
                      // play): plus stays a circle, AI is a
                      // squircle-leaf. No shadow.
                      borderRadius: DTShape.squircle(46),
                    ),
                    child: Center(
                      child: Pulse(
                        child: AiMark(size: 26, color: ink.lime),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                    top: -7, right: -5, child: NewBadge('ai-button')),
                if (text.isNotEmpty || hasDraft)
                  Positioned(
                    bottom: 1,
                    right: 1,
                    child: DiamondDot(size: 10, color: ink.lime),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Expanded: large floating writing window (v10.2.2: almost
  /// full width, above the keyboard, tall field). Typing
  /// animates: the field grows smoothly as text wraps
  /// (AnimatedSize), the AI mark pulses on every keystroke, and
  /// the send button morphs disabled -> active. Close collapses
  /// back to the floating pair, keeping the typed text/draft.
  Widget _expandedBox(BuildContext context, List<String> suggestions,
      String text, int fieldLines) {
    return Container(
      key: const ValueKey('ai-expand-box'),
      width: double.infinity,
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: ink.surfaceRaised,
        borderRadius: BorderRadius.circular(DTRadius.xl + DTSpacing.xs),
        boxShadow: DTElevation.raised,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Typing pulse: restarts on every keystroke
              // (_typeTick), a small spongy pop of the AI mark.
              TweenAnimationBuilder<double>(
                key: ValueKey('ai-typing-pulse-${state._typeTick}'),
                tween: Tween(begin: 1.16, end: 1.0),
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                builder: (context, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: ink.limeSoft,
                    borderRadius: DTShape.squircle(42),
                  ),
                  child: AiMark(size: 25, color: ink.lime),
                ),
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
                        NewBadge('ai-box'),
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
                    borderRadius: DTShape.squircle(38),
                  ),
                  child: AppIcon(Icons.keyboard_arrow_down,
                      size: DTIcon.lg, color: ink.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: K.s12),
          // Smooth height growth as text wraps/grows while typing.
          AnimatedSize(
            key: const ValueKey('ai-field-animated-size'),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.bottomCenter,
            child: TextField(
              controller: state._typed,
              focusNode: state._focus,
              scrollController: state._aiScroll,
              // Large writing area, growing UPWARD: full line
              // always visible, never hidden sideways.
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              minLines: 4,
              maxLines: fieldLines < 4 ? 4 : fieldLines,
              onChanged: (_) => state.update(() {
                state._reviewOpen = false;
                state._typeTick++;
              }),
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
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(K.s16),
              ),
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
                            state.update(() => state._typeTick++);
                            state._focus.requestFocus();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: DTSpacing.md, vertical: 7),
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius: DTShape.chip,
                              boxShadow: DTElevation.card,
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
                  : Semantics(
                      button: true,
                      label: 'OK — review before saving',
                      child: PressScale(
                        key: const ValueKey('ai-send-button'),
                        onTap: () => state._submit(state._typed.text),
                        // Send morph: small quiet squircle while
                        // empty, grows + turns orange with text.
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          width: text.isEmpty ? 46 : 56,
                          height: text.isEmpty ? 46 : 56,
                          decoration: BoxDecoration(
                            color: text.isEmpty ? ink.surface2 : ink.lime,
                            borderRadius:
                                DTShape.squircle(text.isEmpty ? 46 : 56),
                          ),
                          child: AnimatedScale(
                            scale: text.isEmpty ? 0.9 : 1.0,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            child: AppIcon(Icons.arrow_upward,
                                size: 25,
                                color:
                                    text.isEmpty ? ink.textFaint : ink.onLime),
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

  Widget _reviewCard(
      BuildContext context, List<_Draft> drafts, double draftTotal) {
    final store = state.store;
    return Container(
      key: const ValueKey('ai-review-card'),
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.72),
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(DTRadius.xl + DTSpacing.xs),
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
                  // Back: AI box returns exactly as it was.
                  Semantics(
                    button: true,
                    label: 'Back to AI writing',
                    child: PressScale(
                      key: const ValueKey('ai-review-back'),
                      onTap: state.backToAiBox,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: ink.surface2,
                          borderRadius: DTShape.squircle(38),
                        ),
                        child: AppIcon(Icons.arrow_back,
                            size: DTIcon.md, color: ink.text),
                      ),
                    ),
                  ),
                  const SizedBox(width: K.s12),
                  Expanded(
                    child: Text(
                      'AI understood — edit, then Save',
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  NewBadge('ai-review'),
                ],
              ),
            ),
            const SizedBox(height: DTSpacing.sm),
            Text(
                'Nothing is saved until you tap Save. Back returns to your writing.',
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
                    boxShadow: DTElevation.card,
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
                            borderRadius: DTShape.button,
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
                      boxShadow: DTElevation.card,
                      borderRadius: DTShape.button,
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
                        borderRadius: DTShape.button,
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
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: d.categoryId == c.id
                                ? ink.forest
                                : ink.surface2,
                            borderRadius: DTShape.chip,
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
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: d.wallet == w ? ink.forest : ink.surface2,
                            borderRadius: DTShape.chip,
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
                borderRadius: DTShape.chip,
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
