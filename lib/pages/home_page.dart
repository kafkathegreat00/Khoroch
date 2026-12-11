// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/command.dart';
import '../services/groq.dart';
import '../services/parser.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';
import '../widgets/poster.dart';
import '../widgets/salu_icons.dart';
import 'debts_page.dart';
import 'edit_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';

/// App shell — iOS tab bar, redesigned: white pill floating above
/// the safe area, Salu icons, the selected tab's icon redraws.
/// Order: Home, Debts, Insights, Settings.
class HomePage extends StatefulWidget {
  final Store store;
  const HomePage({super.key, required this.store});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  Store get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final pages = <Widget>[
      _Dashboard(store: store),
      DebtsPage(store: store),
      StatsPage(store: store),
      SettingsPage(store: store),
    ];
    const tabs = [
      (SaluIconKind.home, 'Home'),
      (SaluIconKind.debts, 'Debts'),
      (SaluIconKind.insights, 'Insights'),
      (SaluIconKind.settings, 'Settings'),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(K.s16, 0, K.s16, K.s12),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: ink.surface,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: PressScale(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _tab = i);
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SaluIcon(
                            tabs[i].$1,
                            size: 24,
                            color: i == _tab ? ink.primary : ink.textMuted,
                            active: i == _tab,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tabs[i].$2,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontSize: 10,
                                  color:
                                      i == _tab ? ink.primary : ink.textMuted,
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
        backgroundColor: ink.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.r28)),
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
                      a.destructive ? SaluIconKind.delete : SaluIconKind.spark,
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
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.r28)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration:
                  BoxDecoration(color: ink.primary, shape: BoxShape.circle),
              child:
                  SaluIcon(SaluIconKind.spark, color: ink.onPrimary, size: 24),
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

  void _focusComposer() {
    _typedFocus.requestFocus();
    HapticFeedback.selectionClick();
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
        final visible = _visible;
        final weekTotal =
            store.last7Days.fold<double>(0, (s, d) => s + d.total);
        final byCat = store.monthByCategory;
        final topCat = byCat.isEmpty ? null : byCat.first;
        final biggest = store.biggestThisMonth;
        final safe = store.safeToSpendPerDay;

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
          children: [
            Expanded(
              child: CustomScrollView(
                physics: const ClampingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(K.s24, K.s16, K.s24, 0),
                    sliver: SliverList.list(children: [
                      // Date line.
                      Row(
                        children: [
                          Text(
                            '${_weekday(now.weekday)} · ${now.day} ${_month(now.month)}'
                                .toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              letterSpacing: 1.6,
                            ),
                          ),
                          const Spacer(),
                          PressScale(
                            onTap: () => Navigator.of(context).push(
                              KPageRoute(
                                builder: (_) => EditPage(store: store),
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: ink.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SaluIcon(SaluIconKind.add,
                                      size: 16, color: ink.onPrimary),
                                  const SizedBox(width: 4),
                                  Text('Add',
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                              color: ink.onPrimary,
                                              fontSize: 14)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: K.s24),
                      // ---- Poster hero ----
                      PosterHero(
                        name: store.userName,
                        monthTotal: store.monthTotal,
                        todayTotal: store.todayTotal,
                        weekTotal: weekTotal,
                        lastMonthTotal: store.lastMonthTotal,
                      ),
                      const SizedBox(height: K.s32),
                      // ---- Pinterest pins: highlights ----
                      SizedBox(
                        height: 190,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          children: [
                            PinCard(
                              art: 'assets/art/insights_banner.svg',
                              caption: 'Biggest',
                              value:
                                  biggest == null ? '—' : taka(biggest.amount),
                              footnote: biggest?.note ?? 'Nothing yet',
                            ),
                            const SizedBox(width: K.s12),
                            PinCard(
                              art: 'assets/art/hero_poster.svg',
                              caption: 'Safe / day',
                              value: safe == null ? '—' : taka(safe),
                              footnote: store.monthlyBudget > 0
                                  ? 'of ${taka(store.monthlyBudget)} budget'
                                  : 'Set a budget in Settings',
                            ),
                            const SizedBox(width: K.s12),
                            PinCard(
                              art: 'assets/art/onboard_organise.svg',
                              caption: 'Top category',
                              value: topCat == null
                                  ? '—'
                                  : store.categoryById(topCat.key).label,
                              footnote: topCat == null
                                  ? 'Nothing yet'
                                  : taka(topCat.value),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: K.s32),
                      // ---- Search + filter ----
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search expenses',
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(12),
                            child: SaluIcon(SaluIconKind.search,
                                size: 20, color: ink.textMuted),
                          ),
                          filled: true,
                          fillColor: ink.surface,
                        ),
                      ),
                      const SizedBox(height: K.s12),
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _FilterChip(
                              label: 'All',
                              selected: _filterCategory == null,
                              onTap: () =>
                                  setState(() => _filterCategory = null),
                            ),
                            for (final c in store.categories)
                              _FilterChip(
                                label: c.label,
                                selected: _filterCategory == c.id,
                                onTap: () => setState(() => _filterCategory =
                                    _filterCategory == c.id ? null : c.id),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: K.s24),
                      Row(
                        children: [
                          Text(
                            'YOUR MONTH, PINNED',
                            style: theme.textTheme.labelMedium?.copyWith(
                              letterSpacing: 2.5,
                              fontSize: 11,
                              color: ink.accent,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${visible.length} ${visible.length == 1 ? 'expense' : 'expenses'}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: K.s16),
                    ]),
                  ),
                  // ---- Masonry expense pins ----
                  if (visible.isEmpty)
                    SliverPadding(
                      padding:
                          const EdgeInsets.fromLTRB(K.s24, 0, K.s24, K.s24),
                      sliver: SliverList.list(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(K.r20),
                          child: Container(
                            color: ink.surface,
                            padding: const EdgeInsets.all(K.s24),
                            child: Column(
                              children: [
                                const ArtImage(
                                  'assets/art/empty.svg',
                                  height: 180,
                                ),
                                const SizedBox(height: K.s16),
                                Text(
                                  'Nothing here yet.',
                                  style: theme.textTheme.headlineSmall,
                                ),
                                const SizedBox(height: K.s8),
                                Text(
                                  'Type your first expense below —\n“cha 50” is enough.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: ink.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ]),
                    )
                  else
                    SliverPadding(
                      padding:
                          const EdgeInsets.fromLTRB(K.s24, 0, K.s24, K.s24),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  for (var i = 0; i < visible.length; i += 2)
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: K.s12),
                                      child: StaggerIn(
                                        index: i,
                                        child: ExpensePin(
                                          expense: visible[i],
                                          category: store.categoryById(
                                              visible[i].categoryId),
                                          onTap: () =>
                                              Navigator.of(context).push(
                                            KPageRoute(
                                              builder: (_) => EditPage(
                                                store: store,
                                                existing: visible[i],
                                              ),
                                            ),
                                          ),
                                          onDelete: () =>
                                              _deleteWithUndo(visible[i]),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: K.s12),
                            Expanded(
                              child: Column(
                                children: [
                                  const SizedBox(height: K.s24),
                                  for (var i = 1; i < visible.length; i += 2)
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: K.s12),
                                      child: StaggerIn(
                                        index: i,
                                        child: ExpensePin(
                                          expense: visible[i],
                                          category: store.categoryById(
                                              visible[i].categoryId),
                                          onTap: () =>
                                              Navigator.of(context).push(
                                            KPageRoute(
                                              builder: (_) => EditPage(
                                                store: store,
                                                existing: visible[i],
                                              ),
                                            ),
                                          ),
                                          onDelete: () =>
                                              _deleteWithUndo(visible[i]),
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
                  const SliverToBoxAdapter(child: SizedBox(height: 8)),
                ],
              ),
            ),
            // ---- AI composer: the floating white pill ----
            _Composer(
              controller: _typed,
              focus: _typedFocus,
              busy: _busy,
              busyLabel: _busyLabel,
              previewAmount: previewAmount,
              previewTitle: previewTitle,
              selectedCategory: selectedCategory,
              chosenDate: _chosenDate,
              suggestions: suggestions,
              onSubmit: _submit,
              onFocusComposer: _focusComposer,
              onPickDate: _pickComposerDate,
              onClearDate: () => setState(() => _chosenDate = null),
              onChooseCategory: (id) => setState(() => _chosenCategory = id),
              onApplySuggestion: _applySuggestion,
              onApplyAmountChip: _applyAmountChip,
              store: store,
            ),
          ],
        );
      },
    );
  }
}

String _weekday(int w) => const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][w - 1];

String _month(int m) => const [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ][m - 1];

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: K.s8),
      child: PressScale(
        onTap: onTap,
        child: AnimatedContainer(
          duration: K.fast,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? ink.primary : ink.surface,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontSize: 13,
              color: selected ? ink.onPrimary : ink.text,
            ),
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final bool busy;
  final String busyLabel;
  final double? previewAmount;
  final String previewTitle;
  final String selectedCategory;
  final DateTime? chosenDate;
  final List<String> suggestions;
  final Future<void> Function(String) onSubmit;
  final VoidCallback onFocusComposer;
  final VoidCallback onPickDate;
  final VoidCallback onClearDate;
  final ValueChanged<String> onChooseCategory;
  final ValueChanged<String> onApplySuggestion;
  final ValueChanged<int> onApplyAmountChip;
  final Store store;

  const _Composer({
    required this.controller,
    required this.focus,
    required this.busy,
    required this.busyLabel,
    required this.previewAmount,
    required this.previewTitle,
    required this.selectedCategory,
    required this.chosenDate,
    required this.suggestions,
    required this.onSubmit,
    required this.onFocusComposer,
    required this.onPickDate,
    required this.onClearDate,
    required this.onChooseCategory,
    required this.onApplySuggestion,
    required this.onApplyAmountChip,
    required this.store,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final open = focus.hasFocus || controller.text.isNotEmpty;
    final hasPreview = previewTitle.trim().isNotEmpty || previewAmount != null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, 0),
        child: Container(
          decoration: BoxDecoration(
            color: ink.surface,
            borderRadius: BorderRadius.circular(K.r28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(K.s16, K.s12, K.s16, K.s12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (open && hasPreview) ...[
                Row(
                  children: [
                    if (previewAmount != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: ink.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          taka(previewAmount!),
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
                      onTap: onPickDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: ink.surface2,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SaluIcon(SaluIconKind.calendar,
                                size: 14, color: ink.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              chosenDate == null
                                  ? 'Today'
                                  : dayLabel(chosenDate!),
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: K.s8),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final c in store.categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: PressScale(
                            onTap: () => onChooseCategory(c.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: selectedCategory == c.id
                                    ? c.ink
                                    : ink.surface2,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                c.label,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontSize: 12,
                                  color: selectedCategory == c.id
                                      ? Colors.white
                                      : ink.text,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: K.s8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final s in suggestions.take(4))
                        PressScale(
                          onTap: () => onApplySuggestion(s),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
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
                if (controller.text.trim().isEmpty) ...[
                  const SizedBox(height: K.s8),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final v in [20, 50, 100, 500])
                        PressScale(
                          onTap: () => onApplyAmountChip(v),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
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
              ],
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: ink.primary,
                      shape: BoxShape.circle,
                    ),
                    child: SaluIcon(SaluIconKind.spark,
                        size: 18, color: ink.onPrimary),
                  ),
                  const SizedBox(width: K.s12),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focus,
                      textInputAction: TextInputAction.send,
                      onSubmitted: onSubmit,
                      onChanged: (_) {},
                      decoration: InputDecoration(
                        hintText: busy
                            ? busyLabel
                            : 'type in Bangla… I’ll organise it all',
                        hintStyle: theme.textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: ink.textMuted,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (busy)
                    const ThinkingDots()
                  else
                    PressScale(
                      onTap: () => onSubmit(controller.text),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: ink.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.arrow_upward,
                            size: 20, color: ink.onPrimary),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
