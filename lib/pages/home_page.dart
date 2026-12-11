// ignore_for_file: type=lint, deprecated_member_use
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
import 'debts_page.dart';
import 'edit_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';

/// App shell — standard iOS tab bar: full-width, icons + labels,
/// active tab emerald, inactive grey. Order: Home, Debts,
/// Insights, Settings. Nothing floats, nothing hides.
class HomePage extends StatefulWidget {
  final Store store;
  const HomePage({super.key, required this.store});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  Store get store => widget.store;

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
      StatsPage(store: store),
      SettingsPage(store: store),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) {
          HapticFeedback.selectionClick();
          setState(() => _tab = i);
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: ink.surface,
        selectedItemColor: ink.primary,
        unselectedItemColor: ink.textMuted,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: AppIcon(CupertinoIcons.house, size: 24),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: AppIcon(CupertinoIcons.person_2, size: 24),
            label: 'Debts',
          ),
          BottomNavigationBarItem(
            icon: AppIcon(CupertinoIcons.chart_pie, size: 24),
            label: 'Insights',
          ),
          BottomNavigationBarItem(
            icon: AppIcon(CupertinoIcons.gear, size: 24),
            label: 'Settings',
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

        final greeting = greetingFor(now);
        final delta = store.lastMonthTotal > 0
            ? (store.monthTotal - store.lastMonthTotal) / store.lastMonthTotal
            : 0.0;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Home'),
            actions: [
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
            padding: const EdgeInsets.only(bottom: K.s24),
            children: [
              // ---- Header: greeting + month total, standard sizes ----
              Padding(
                padding: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$greeting, ${store.userName}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ink.textMuted,
                      ),
                    ),
                    const SizedBox(height: K.s4),
                    AnimatedTaka(
                      value: store.monthTotal,
                      style: theme.textTheme.displayLarge,
                      format: (v) =>
                          '৳${v.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                    ),
                    const SizedBox(height: K.s4),
                    Text(
                      'Spent this month'
                      '${store.lastMonthTotal > 0 ? (delta >= 0 ? ' · ${(delta * 100).round()}% more than last month' : ' · ${(-delta * 100).round()}% less than last month') : ''}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              // ---- Summary card: Today / This week / Safe per day ----
              const SectionLabel('Summary'),
              GroupCard(
                children: [
                  _SummaryRow(
                    label: 'Today',
                    value: taka(store.todayTotal),
                  ),
                  _SummaryRow(
                    label: 'This week',
                    value: taka(weekTotal),
                  ),
                  _SummaryRow(
                    label: 'Safe to spend per day',
                    value: safe == null ? 'Set a budget' : taka(safe),
                  ),
                ],
              ),
              // ---- AI composer: one labelled card, obvious Send ----
              const SectionLabel('Add with AI'),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: K.s16),
                padding: const EdgeInsets.all(K.s16),
                decoration: BoxDecoration(
                  color: ink.surface,
                  borderRadius: BorderRadius.circular(K.r16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppIcon(CupertinoIcons.sparkles,
                            size: 20, color: ink.primary),
                        const SizedBox(width: K.s8),
                        Expanded(
                          child: TextField(
                            controller: _typed,
                            focusNode: _typedFocus,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _submit,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: _busy
                                  ? _busyLabel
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
                        _busy
                            ? const ThinkingDots()
                            : PressScale(
                                onTap: () => _submit(_typed.text),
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
                    if (previewTitle.trim().isNotEmpty ||
                        previewAmount != null) ...[
                      const SizedBox(height: K.s12),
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
                            onTap: _pickComposerDate,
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
                                  AppIcon(CupertinoIcons.calendar,
                                      size: 14, color: ink.textMuted),
                                  const SizedBox(width: 4),
                                  Text(
                                    _chosenDate == null
                                        ? 'Today'
                                        : dayLabel(_chosenDate!),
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
                                  onTap: () =>
                                      setState(() => _chosenCategory = c.id),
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
                                      style:
                                          theme.textTheme.labelLarge?.copyWith(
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
                              onTap: () => _applySuggestion(s),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  border: Border.all(color: ink.line),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child:
                                    Text(s, style: theme.textTheme.labelMedium),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (_typed.text.trim().isEmpty) ...[
                      const SizedBox(height: K.s12),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final v in [20, 50, 100, 500])
                            PressScale(
                              onTap: () => _applyAmountChip(v),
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
                    Text(
                      'Type messy Bangla — the AI splits it into separate expenses, fixes titles and dates.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              // ---- Search + filter ----
              const SectionLabel('Expenses'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: K.s16),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search expenses',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: AppIcon(CupertinoIcons.search,
                          size: 20, color: ink.textMuted),
                    ),
                    filled: true,
                    fillColor: ink.surface,
                  ),
                ),
              ),
              const SizedBox(height: K.s12),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: K.s16),
                  children: [
                    _FilterChip(
                      label: 'All',
                      selected: _filterCategory == null,
                      onTap: () => setState(() => _filterCategory = null),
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
              const SizedBox(height: K.s16),
              // ---- Expense list: standard rows, swipe to delete ----
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: K.s16),
                  child: Container(
                    padding: const EdgeInsets.all(K.s24),
                    decoration: BoxDecoration(
                      color: ink.surface,
                      borderRadius: BorderRadius.circular(K.r16),
                    ),
                    child: Column(
                      children: [
                        AppIcon(CupertinoIcons.doc_text,
                            size: 36, color: ink.textMuted),
                        const SizedBox(height: K.s16),
                        Text('No expenses yet',
                            style: theme.textTheme.headlineSmall),
                        const SizedBox(height: K.s8),
                        Text(
                          'Type an expense above, or tap Add.',
                          textAlign: TextAlign.center,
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
                  ),
                )
              else
                GroupCard(
                  children: [
                    for (final e in visible)
                      Dismissible(
                        key: ValueKey(e.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: ink.danger,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: K.s16),
                          child: AppIcon(CupertinoIcons.trash,
                              size: 20, color: Colors.white),
                        ),
                        onDismissed: (_) => _deleteWithUndo(e),
                        child: _ExpenseRow(
                          expense: e,
                          category: store.categoryById(e.categoryId),
                          onTap: () => Navigator.of(context).push(
                            KPageRoute(
                              builder: (_) =>
                                  EditPage(store: store, existing: e),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: K.s16, vertical: 14),
      child: Row(
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          const Spacer(),
          Text(value,
              style: theme.textTheme.headlineSmall?.copyWith(fontSize: 17)),
        ],
      ),
    );
  }
}

/// One standard list row: grey icon tile, title, category · date,
/// amount, chevron. Tap to open. Nothing hidden.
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
        padding: const EdgeInsets.symmetric(horizontal: K.s16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: ink.surface2,
                borderRadius: BorderRadius.circular(12),
              ),
              child: AppIcon(category.icon, size: 22),
            ),
            const SizedBox(width: K.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.note.isEmpty ? category.label : expense.note,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${category.label} · ${dayLabel(expense.date)}${expense.pinned ? ' · Pinned' : ''}',
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: K.s8),
            Text(
              taka(expense.amount),
              style: theme.textTheme.headlineSmall?.copyWith(fontSize: 17),
            ),
            const SizedBox(width: K.s4),
            AppIcon(CupertinoIcons.chevron_right,
                size: 16, color: ink.textMuted),
          ],
        ),
      ),
    );
  }
}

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
