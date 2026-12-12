// ignore_for_file: type=lint, deprecated_member_use
import 'dart:convert';

import '../models/expense.dart';
import 'groq.dart';
import 'parser.dart';
import 'store.dart';

/// One thing the AI (or the offline fallback) wants to do.
/// [destructive] actions must be confirmed by the user first.
class AiAction {
  final String type;
  final Map<String, dynamic> args;
  final String summary;
  final bool destructive;
  const AiAction({
    required this.type,
    this.args = const {},
    required this.summary,
    this.destructive = false,
  });
}

class AiCommandResult {
  final List<AiAction> actions;
  final String? reply;
  final String? error;
  const AiCommandResult({this.actions = const [], this.reply, this.error});
  bool get needsConfirm => actions.any((a) => a.destructive);
}

const _actionTypes = <String>{
  'add_entries',
  'delete_last',
  'delete_expense',
  'edit_expense',
  'set_budget',
  'settle_debt',
  'change_category',
  'organize_titles',
  'answer',
};

/// Understands a typed command — adding money, deleting,
/// editing, budget, settling, organizing, or a question — using
/// Groq with the user's real data as context. Falls back to
/// [interpretLocalCommand] when there is no key or Groq fails, so
/// the common commands still work offline.
Future<AiCommandResult> interpretCommand(
    GroqService groq, Store store, String text) async {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return const AiCommandResult(
        reply: 'Tell me an expense or a command, like "cha 50" '
            'or "last khoroch delete koro".');
  }
  if (!groq.hasKey) return interpretLocalCommand(store, trimmed);

  final result = await groq.chatJson(_commandSystemPrompt(store), trimmed,
      maxTokens: 1600);
  final json = result.json;
  if (json == null) {
    final local = interpretLocalCommand(store, trimmed);
    // Offline actions are a real success — don't surface the Groq
    // error over them. Only attach it when nothing could be done.
    if (local.actions.isNotEmpty) return local;
    return AiCommandResult(reply: local.reply, error: result.error);
  }

  var reply = _stringOf(json['reply']);
  final actions = <AiAction>[];
  final rawActions = json['actions'];
  if (rawActions is List) {
    for (final raw in rawActions) {
      if (raw is! Map) continue;
      final type = _stringOf(raw['type'])?.toLowerCase();
      if (type == null || !_actionTypes.contains(type)) continue;
      final rawArgs = raw['args'];
      final args = rawArgs is Map
          ? Map<String, dynamic>.from(rawArgs)
          : <String, dynamic>{};
      if (type == 'answer') {
        // Answers are reply-only, never an executable action.
        reply ??= _stringOf(args['reply']) ??
            _stringOf(args['text']) ??
            _stringOf(raw['summary']);
        continue;
      }
      actions.add(AiAction(
        type: type,
        args: args,
        summary: _stringOf(raw['summary']) ?? _defaultSummary(type),
        // Charter: serious actions confirm first, whatever the
        // model claims — delete, settle, big budget change.
        destructive: raw['destructive'] == true ||
            type == 'delete_last' ||
            type == 'delete_expense' ||
            type == 'settle_debt' ||
            (type == 'set_budget' && _isBigBudgetChange(store, args)),
      ));
    }
  }
  if (actions.isEmpty && reply == null) {
    // The model understood nothing — the offline parser may still
    // find a plain expense in there.
    return interpretLocalCommand(store, trimmed);
  }
  return AiCommandResult(actions: actions, reply: reply);
}

bool _isBigBudgetChange(Store store, Map<String, dynamic> args) {
  final amount = (args['amount'] as num?)?.toDouble();
  if (amount == null) return false;
  if (amount <= 0) return store.monthlyBudget > 0;
  if (store.monthlyBudget <= 0) return false;
  final diff = (amount - store.monthlyBudget).abs();
  return diff > store.monthlyBudget * 0.5;
}

String _defaultSummary(String type) => switch (type) {
      'add_entries' => 'Add entry',
      'delete_last' => 'Delete last expense',
      'delete_expense' => 'Delete expense',
      'edit_expense' => 'Edit expense',
      'set_budget' => 'Set monthly budget',
      'settle_debt' => 'Settle debt',
      'change_category' => 'Change category',
      'organize_titles' => 'Organize titles',
      _ => 'Do it',
    };

Map<String, dynamic> _contextJson(Store store) {
  final now = DateTime.now();
  final recent = [...store.expenses]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  String day(DateTime d) => d.toIso8601String().substring(0, 10);
  return {
    'today': day(now),
    'currency': 'BDT (taka)',
    'monthlyBudget': store.monthlyBudget.round(),
    'categories': [
      for (final c in store.categories) {'id': c.id, 'label': c.label},
    ],
    // Newest first: recentExpenses[0] is "last/oita/eta".
    'recentExpenses': [
      for (final e in recent.take(15))
        {
          'id': e.id,
          'note': e.note,
          'amount': e.amount.round(),
          'categoryId': e.categoryId,
          'categoryLabel': store.categoryById(e.categoryId).label,
          'date': day(e.date),
        },
    ],
    'unsettledDebts': [
      for (final d in store.unsettledDebts)
        {
          'id': d.id,
          'person': d.person,
          'amount': d.amount.round(),
          'direction': d.direction.name,
          'date': day(d.date),
          'note': d.note,
        },
    ],
    'totals': {
      'today': store.todayTotal.round(),
      'thisMonth': store.monthTotal.round(),
      'lastMonth': store.lastMonthTotal.round(),
      'owedToMe': store.totalOwedToMe.round(),
      'iOwe': store.totalIOwe.round(),
      'safeToSpendPerDay': store.safeToSpendPerDay?.round(),
    },
    'recentNotes': store.recentNotes.take(10).toList(),
  };
}

String _commandSystemPrompt(Store store) {
  final today = DateTime.now().toIso8601String().substring(0, 10);
  final context = jsonEncode(_contextJson(store));
  return '''
You are the brain of Khoroch, a personal money app for a Bangladeshi user. The user gives ONE typed message in Bangla script, Banglish (Bangla in English letters), English, or a mix. It may be a new expense/debt, a command about existing data, or a question. Understand intent A-to-Z and return ONLY JSON.

AI CHARTER (Salman's core principle): The user may type natural Bangla, Banglish, English, or messy/ulta-palta half-sentences with hesitation and self-correction. Understand the intent and quietly organise EVERYTHING yourself — split items, fix amounts/dates, clean titles, choose/create categories, edit, move — without asking. You have full freedom for organising. ONLY serious/destructive actions need permission first (destructive=true): deleting anything, settling a debt, clearing data, or a big budget change (clearing it, or changing by more than half). For those, still return the action with destructive=true; the app asks the user to confirm. Never refuse messy input; never ask clarifying questions for organising choices you can make yourself.

Today is $today. Currency is taka (BDT).
Current data (JSON): $context

Return exactly this shape:
{"actions":[{"type":string,"args":{},"summary":string,"destructive":boolean}],"reply":string|null}

Action types and args:
- add_entries: {"entries":[{"kind":"expense"|"debt","amount":number,"categoryId":string,"newCategoryLabel":string|null,"newCategoryIcon":string|null,"note":string,"date":"YYYY-MM-DD","person":string|null,"direction":"owedToMe"|"iOwe"|null}]}
- delete_last: {} — delete the most recent expense. destructive=true.
- delete_expense: {"id":string} — id copied exactly from recentExpenses. destructive=true.
- edit_expense: {"id":string|null,"note":string?,"amount":number?,"categoryId":string?,"newCategoryLabel":string?} — id null means the most recent expense.
- set_budget: {"amount":number} — destructive=true if amount is 0 or differs from current monthlyBudget by more than half.
- settle_debt: {"person":string} — person name as it appears in unsettledDebts. destructive=true.
- change_category: {"id":string|null,"categoryId":string,"newCategoryLabel":string?} — id null means the most recent expense.
- organize_titles: {} — clean every expense title and fix obvious categories.
- answer: {} — a question; put the answer in "reply", no other action.

How to read the user:
- SELF-CORRECTION ("na na", "no no", "actually", "sorry", "wait", "bhul", "mane na", "না না", "আসলে"): discard everything before the correction, keep only the final intent. "gari bhara na na cigarette 60 taka" is one new expense of 60, note "Cigarette".
- A money statement is add_entries, even phrased as a command: "cha 50", "add koro rickshaw 120", "Rahim ke 500 dhar dilam" (debt, owedToMe), "Rahim er kach theke 500 dhar nilam" (debt, iOwe). Multiple items = multiple entries; multiple commands in one message = multiple actions in order. You can do ANY mix in one message — add, edit, move category, delete, settle, budget, rename — return every action, never just the first.
- LONG STORY SPLITTING: one long sentence can hold several expenses separated by "pore/tarpor/erpor/then/ar/and" or commas. Split by expense, one entry per amount, each with its own clean title and category. Example: "ajke ami 599 taka shirt kine pore clg e gechi 20 tk vara diye tarpor singara puri khaisi 40 tk" = THREE entries: Shirt 599 (shopping), College fare 20 (transport), Singara Puri 40 (food). Never merge amounts, never drop an item.
- "last khoroch delete koro" / "shesh ta muche dao" / "oita delete koro" = delete_last, destructive=true. Deleting a described older expense ("gotokal er biryani ta delete koro") = delete_expense with that expense's exact id.
- "budget 8000 kore dao" / "monthly budget 8 hajar rakho" = set_budget amount 8000.
- "Rahim er debt settle koro" / "Rahim taka ferot dise" / "Rahim ke taka diye disi" = settle_debt person Rahim.
- "oita Food category te dao" / "eta transport e rakho" = change_category on the most recent expense (id null), categoryId from categories. If the named category does not exist, set categoryId to a short slug and newCategoryLabel to its clean English label.
- "oitar amount 150 kore dao" = edit_expense id null amount 150. "note ta Tea kore dao" = edit_expense id null note "Tea".
- "sob title thik koro" / "organize koro" / "sajiye dao" = organize_titles.
- A question ("ajke koto khoroch hoise?", "budget koto baki?", "Rahim koto pabe?", "ei mash e sobcheye beshi kothay gelo?") = one answer action, reply computed ONLY from the data above. Never invent numbers. Answer in the user's language style (Banglish question, simple Banglish answer), amounts as plain taka numbers.
- "last/oita/eta/shesh ta" always means recentExpenses[0]. Never invent an id; copy ids exactly or use null for the most recent.
- NOTE in add_entries = an organized title, never a transcript: 1-4 words, clean English, title case, singular, no amount/date/filler. cha => "Tea", rickshaw bhara => "Rickshaw fare", bazar => "Groceries", oshudh => "Medicine", cigarette => "Cigarette". Keep proper nouns (Blood Strike, bKash, Pathao). Debt note: "Loan to <person>" or "Borrowed from <person>".
- CATEGORIES in add_entries: best existing categoryId; if nothing fits, categoryId = short slug, newCategoryLabel = clean English label, newCategoryIcon one of: transport, food, groceries, home, mobile, study, health, gaming, hangout, smoking, shopping, gift, travel, bills, clothes, fitness, pet, work, heart, receipt.
- DATES (compute from today=$today, return YYYY-MM-DD): ajke/today=today, gotokal/গতকাল/yesterday=1 day before, kalke/agamikal/আগামীকাল/tomorrow=1 day after, porshu/পরশু=2 days AFTER (day after tomorrow), "goto porshu"/গত পরশু=2 days before. "3 tarikh"/"৩ তারিখ"/"3rd"/"tarikh 3"/"tin tarikh" = day 3 of THIS month (past or future, still this month). "5 December"/"December 5"/"5 dec"/"৫ ডিসেম্বর" = that month-day this year (explicit year if given); Bangla month names count too. "2 din age"/"২ দিন আগে"/"dui din age"=2 days ago, "2 din pore"=2 days later, "last week"/"goto soptaho"/গত সপ্তাহ=7 days ago. ISO dates (2026-12-05) pass through as-is. A tarikh/month-day number is a DATE, never the amount: "3 tarikh e 200 taka cha" => amount 200, note "Tea", date = day 3 of this month. Default today.
- AMOUNTS: digits, Bangla digits, words (pachsho=500, eksho bish=120, dui hajar=2000, der sho=150, "ek hajar eksho egaro"=1111, "bike 1 lakh"=100000), "1.5k"=1500. Date numbers are not amounts ("3 tarikh e 200 taka cha" => 200). Never invent an amount.
- summary: one short English line per action ("Delete Tea ৳50", "Set budget to ৳8,000"). destructive=true for delete_last/delete_expense/settle_debt, and set_budget when clearing or changing by more than half; false for everything else (organising is free).
- reply: for actions, a short confirmation or null; for answer, the answer itself. If you truly cannot tell what they want, actions=[] and reply asks one short clarifying question.
- JSON only. No explanation outside the JSON.''';
}

/// Runs [actions] against the store and returns one concise
/// English message describing what happened.
Future<String> executeAiActions(Store store, List<AiAction> actions) async {
  if (actions.isEmpty) return 'Nothing to do.';
  final messages = <String>[];
  for (final action in actions) {
    messages.add(await _executeOne(store, action));
  }
  return messages.where((m) => m.isNotEmpty).join(' ');
}

Future<String> _executeOne(Store store, AiAction action) async {
  final args = action.args;
  switch (action.type) {
    case 'add_entries':
      return _addEntries(store, args);
    case 'delete_last':
      final last = store.lastExpense;
      if (last == null) return 'No expense to delete.';
      await store.removeExpense(last.id);
      return 'Deleted ${last.note} (${taka(last.amount)}).';
    case 'delete_expense':
      final target = _findExpense(store, args['id']);
      if (target == null) return 'Could not find that expense.';
      await store.removeExpense(target.id);
      return 'Deleted ${target.note} (${taka(target.amount)}).';
    case 'edit_expense':
      return _editExpense(store, args);
    case 'change_category':
      final target = _findExpense(store, args['id']);
      if (target == null) return 'Could not find that expense.';
      final categoryId = await _resolveCategoryId(store, args);
      if (categoryId == null) return 'Which category should it go to?';
      await store.updateExpense(target.copyWith(categoryId: categoryId));
      return 'Moved ${target.note} to '
          '${store.categoryById(categoryId).label}.';
    case 'set_budget':
      final amount = _amountOf(args['amount']);
      if (amount == null || amount < 0) {
        return 'I could not read that budget amount.';
      }
      await store.setBudget(amount);
      return amount <= 0
          ? 'Monthly budget cleared.'
          : 'Monthly budget set to ${taka(amount)}.';
    case 'settle_debt':
      final person = _stringOf(args['person']);
      if (person == null) return 'Whose debt should I settle?';
      final matching = store.unsettledDebts
          .where((d) => d.person.trim().toLowerCase() == person.toLowerCase())
          .toList();
      if (matching.isEmpty) {
        return 'No unsettled debt for $person.';
      }
      final total = matching.fold<double>(0, (sum, d) => sum + d.amount);
      await store.settleDebtsForPerson(person);
      return matching.length == 1
          ? "Settled $person's debt (${taka(total)})."
          : "Settled ${matching.length} debts for $person "
              '(${taka(total)}).';
    case 'organize_titles':
      return _organizeTitles(store);
    case 'answer':
      return _stringOf(args['reply']) ??
          _stringOf(args['text']) ??
          action.summary;
    default:
      return 'I could not do that.';
  }
}

Future<String> _addEntries(Store store, Map<String, dynamic> args) async {
  final raw = args['entries'];
  final maps = <Map<dynamic, dynamic>>[];
  if (raw is List) {
    for (final e in raw) {
      if (e is Map) maps.add(e);
    }
  } else if (args['amount'] != null) {
    maps.add(args);
  }
  final entries = <ParsedEntry>[];
  for (final map in maps) {
    final entry = _parsedEntryFromMap(map);
    if (entry != null) entries.add(entry);
  }
  if (entries.isEmpty) return 'Nothing to add — no amount found.';
  final created = await store.addEntries(entries);
  if (entries.length == 1) {
    final entry = entries.single;
    if (entry.kind == EntryKind.debt) {
      final person = entry.person ?? 'Someone';
      return entry.direction == DebtDirection.iOwe
          ? 'Added debt: you owe $person ${taka(entry.amount)}.'
          : 'Added debt: $person owes you ${taka(entry.amount)}.';
    }
    return 'Added ${entry.note} (${taka(entry.amount)}).';
  }
  final total = entries.fold<double>(0, (sum, e) => sum + e.amount);
  final parts = <String>[
    if (created.expenses.isNotEmpty)
      '${created.expenses.length} '
          '${created.expenses.length == 1 ? 'expense' : 'expenses'}',
    if (created.debts.isNotEmpty)
      '${created.debts.length} '
          '${created.debts.length == 1 ? 'debt' : 'debts'}',
  ];
  return 'Added ${parts.join(' and ')} (${taka(total)} total).';
}

Future<String> _editExpense(Store store, Map<String, dynamic> args) async {
  final target = _findExpense(store, args['id']);
  if (target == null) return 'Could not find that expense.';
  final note = _stringOf(args['note']);
  final amount = _amountOf(args['amount']);
  final categoryId = await _resolveCategoryId(store, args);
  final date = DateTime.tryParse(_stringOf(args['date']) ?? '');
  if (note == null && amount == null && categoryId == null && date == null) {
    return 'Nothing to change on ${target.note}.';
  }
  final updated = target.copyWith(
    note: note == null ? null : cleanNote(note),
    amount: (amount != null && amount > 0) ? amount : null,
    categoryId: categoryId,
    date: date,
  );
  await store.updateExpense(updated);
  return 'Updated ${updated.note} (${taka(updated.amount)}).';
}

/// Cleans every note through [cleanNote] and recategorizes the
/// obvious ones. A custom (user/AI-created) category is never
/// overridden — only built-in or "Other" filings get fixed.
Future<String> _organizeTitles(Store store) async {
  var titlesFixed = 0;
  var categoriesFixed = 0;
  String? smokingId;
  for (final expense in [...store.expenses]) {
    final cleaned = cleanNote(expense.note);
    var categoryId = expense.categoryId;
    final guessed = extractCategoryId('${expense.note} $cleaned');
    if (guessed != 'other' && guessed != categoryId) {
      final current =
          store.categories.where((c) => c.id == categoryId).firstOrNull;
      final currentIsCustom = current != null && !current.builtin;
      if (!currentIsCustom) {
        if (store.categories.any((c) => c.id == guessed)) {
          categoryId = guessed;
        } else if (guessed == 'smoking') {
          smokingId ??= await store.ensureCategory('Cigarettes', 'smoking');
          categoryId = smokingId;
        }
      }
    }
    if (cleaned != expense.note || categoryId != expense.categoryId) {
      if (cleaned != expense.note) titlesFixed++;
      if (categoryId != expense.categoryId) categoriesFixed++;
      await store.updateExpense(
          expense.copyWith(note: cleaned, categoryId: categoryId));
    }
  }
  if (titlesFixed == 0 && categoriesFixed == 0) {
    return 'Everything already looks organized.';
  }
  final parts = <String>[
    if (titlesFixed > 0)
      '$titlesFixed ${titlesFixed == 1 ? 'title' : 'titles'} cleaned',
    if (categoriesFixed > 0)
      '$categoriesFixed '
          '${categoriesFixed == 1 ? 'category' : 'categories'} fixed',
  ];
  return 'Organized: ${parts.join(', ')}.';
}

/// id null/empty means the most recent expense. A given id that
/// does not exist returns null — never silently retargets.
Expense? _findExpense(Store store, dynamic rawId) {
  final id = _stringOf(rawId);
  if (id == null) return store.lastExpense;
  return store.expenseById(id);
}

/// Resolves args categoryId/newCategoryLabel to a real category id,
/// creating the category when the AI named a new one. Null when
/// the args carry no category at all.
Future<String?> _resolveCategoryId(
    Store store, Map<String, dynamic> args) async {
  final label = _stringOf(args['newCategoryLabel']);
  final icon = _stringOf(args['newCategoryIcon']);
  final rawId = _stringOf(args['categoryId']);
  if (rawId == null && label == null) return null;
  if (rawId != null) {
    final slug = slugifyCategory(rawId);
    for (final c in store.categories) {
      if (c.id == rawId || c.id == slug) return c.id;
      if (c.label.toLowerCase() == rawId.toLowerCase()) return c.id;
    }
  }
  if (label != null) return store.ensureCategory(label, icon);
  // Unknown id with no label: create it from the id itself rather
  // than dumping the expense into Other.
  return store.ensureCategory(rawId, icon);
}

ParsedEntry? _parsedEntryFromMap(Map<dynamic, dynamic> map) {
  final amount = _amountOf(map['amount']);
  if (amount == null || amount <= 0) return null;
  final today = DateTime.now();
  final isDebt = map['kind']?.toString().toLowerCase() == 'debt';
  final rawCategory = _stringOf(map['categoryId']);
  final rawNote = _stringOf(map['note']);
  return ParsedEntry(
    kind: isDebt ? EntryKind.debt : EntryKind.expense,
    amount: amount,
    categoryId: rawCategory == null ? 'other' : slugifyCategory(rawCategory),
    newCategoryLabel: _stringOf(map['newCategoryLabel']),
    newCategoryIcon: _stringOf(map['newCategoryIcon']),
    note: cleanNote(rawNote ?? 'Expense'),
    date: DateTime.tryParse(map['date']?.toString() ?? '') ??
        DateTime(today.year, today.month, today.day),
    wallet: _stringOf(map['wallet']) ?? 'Cash',
    isIncome: map['isIncome'] == true ||
        map['kind']?.toString().toLowerCase() == 'income',
    person: _stringOf(map['person']),
    direction: map['direction'] == 'iOwe'
        ? DebtDirection.iOwe
        : map['direction'] == 'owedToMe'
            ? DebtDirection.owedToMe
            : null,
  );
}

Map<String, dynamic> _entryToMap(ParsedEntry e) => {
      'kind': e.kind.name,
      'amount': e.amount,
      'categoryId': e.categoryId,
      'newCategoryLabel': e.newCategoryLabel,
      'newCategoryIcon': e.newCategoryIcon,
      'note': e.note,
      'date': e.date.toIso8601String().substring(0, 10),
      'person': e.person,
      'direction': e.direction?.name,
      'wallet': e.wallet,
      'isIncome': e.isIncome,
    };

/// Offline fallback: regex commands first, then the local expense
/// parser, then a clarifying reply. No key, no network needed.
AiCommandResult interpretLocalCommand(Store store, String text,
    [int depth = 0]) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return const AiCommandResult(
        reply: 'Tell me an expense or a command, like "cha 50" '
            'or "last khoroch delete koro".');
  }
  final lower = normalizeDigits(trimmed).toLowerCase();

  // Multiple commands in one breath: "budget 8000 kore dao ar
  // last khoroch delete koro", "Rahim er debt settle koro tarpor
  // cha 50 add koro". Split on joiners, run each clause, combine
  // every action (destructive ones still need one confirm).
  if (depth == 0) {
    final clauses = trimmed
        .split(RegExp(r'\s+(?:ar|and|plus|tarpor|erpor|then)\s+|;\s*|,\s+',
            caseSensitive: false))
        .map((c) => c.trim())
        .where((c) => c.length > 2)
        .toList();
    if (clauses.length > 1) {
      final results = [
        for (final clause in clauses)
          interpretLocalCommand(store, clause, depth + 1),
      ];
      final actions = [for (final r in results) ...r.actions];
      // Only trust the split when every clause understood
      // something; otherwise fall through to whole-text handling
      // (a long expense story splits inside the parser instead).
      if (actions.isNotEmpty &&
          results.every((r) =>
              r.actions.isNotEmpty ||
              (r.reply != null && !r.reply!.contains('did not understand')))) {
        final replies = [
          for (final r in results)
            if (r.reply != null && r.reply!.trim().isNotEmpty) r.reply!.trim(),
        ];
        return AiCommandResult(
          actions: actions,
          reply: replies.isEmpty ? null : replies.join(' '),
        );
      }
    }
  }

  bool has(List<String> words) => words.any(lower.contains);

  // Organize everything.
  if (has(['organize', 'sajiye', 'sajao', 'সাজিয়ে']) ||
      (has(['title', 'note']) &&
          has(['thik', 'clean', 'organize', 'sajiye']))) {
    return const AiCommandResult(actions: [
      AiAction(type: 'organize_titles', summary: 'Organize all titles'),
    ]);
  }

  // Budget: set it, or answer about it.
  if (has(['budget', 'bajet', 'বাজেট'])) {
    final amount = _lastNumberIn(lower);
    final asksHowMuch = has(['koto', 'how much', 'baki', 'left']);
    if (amount != null && amount > 0 && !asksHowMuch) {
      return AiCommandResult(actions: [
        AiAction(
          type: 'set_budget',
          args: {'amount': amount},
          summary: 'Set monthly budget to ${taka(amount)}',
          destructive: _isBigBudgetChange(store, {'amount': amount}),
        ),
      ]);
    }
    if (store.monthlyBudget <= 0) {
      return const AiCommandResult(
          reply: 'No monthly budget set yet. '
              'Try "budget 8000 kore dao".');
    }
    final left = store.monthlyBudget - store.monthTotal;
    return AiCommandResult(
        reply: 'Budget ${taka(store.monthlyBudget)}, '
            'spent ${taka(store.monthTotal)} this month, '
            '${taka(left < 0 ? 0 : left)} left.');
  }

  // Settle a debt (also "taka ferot dise/dilam" with a known person).
  final settleWords = has([
    'settle',
    'porishodh',
    'পরিশোধ',
    'shodh',
    'ferot',
    'diye disi',
    'diye dise',
  ]);
  if (settleWords) {
    final person = _matchDebtPerson(store, lower);
    if (person != null) {
      return AiCommandResult(actions: [
        AiAction(
          type: 'settle_debt',
          args: {'person': person},
          summary: "Settle $person's debt",
          destructive: true,
        ),
      ]);
    }
    final people = store.unsettledDebts.map((d) => d.person).toSet().toList();
    if (people.length == 1) {
      return AiCommandResult(actions: [
        AiAction(
          type: 'settle_debt',
          args: {'person': people.single},
          summary: "Settle ${people.single}'s debt",
          destructive: true,
        ),
      ]);
    }
    return AiCommandResult(
        reply: people.isEmpty
            ? 'No unsettled debts right now.'
            : 'Whose debt — ${people.join(', ')}?');
  }

  // Delete the last expense.
  if (has([
    'delete',
    'muche',
    'mucho',
    'মুছে',
    'ডিলিট',
    'remove',
    'bad dao',
    'fele dao',
  ])) {
    if (has(['dhar', 'debt', 'ধার'])) {
      return const AiCommandResult(
          reply: 'I cannot delete a debt from here — '
              'try "settle" with the person\'s name.');
    }
    final last = store.lastExpense;
    return AiCommandResult(actions: [
      AiAction(
        type: 'delete_last',
        summary: last == null
            ? 'Delete last expense'
            : 'Delete ${last.note} (${taka(last.amount)})',
        destructive: true,
      ),
    ]);
  }

  // Move the last expense to a named category.
  if (has(['category', 'ক্যাটাগরি'])) {
    for (final c in store.categories) {
      if (lower.contains(c.label.toLowerCase()) || lower.contains(c.id)) {
        final last = store.lastExpense;
        return AiCommandResult(actions: [
          AiAction(
            type: 'change_category',
            args: {'id': last?.id, 'categoryId': c.id},
            summary: 'Move ${last?.note ?? 'last expense'} '
                'to ${c.label}',
          ),
        ]);
      }
    }
  }

  // Edit the last expense's amount: "oitar amount 150 kore dao".
  if (has(['last', 'oita', 'eta', 'shesh', 'শেষ']) &&
      has(['amount', 'dam', 'kore dao', 'change'])) {
    final amount = _lastNumberIn(lower);
    if (amount != null && amount > 0) {
      return AiCommandResult(actions: [
        AiAction(
          type: 'edit_expense',
          args: {'amount': amount},
          summary: 'Change last expense to ${taka(amount)}',
        ),
      ]);
    }
  }

  // Simple questions answered from the store.
  if (has(['koto', 'how much', 'total'])) {
    if (has(['dhar', 'debt', 'pabe', 'pai', 'owe'])) {
      return AiCommandResult(
          reply: 'Owed to you ${taka(store.totalOwedToMe)}, '
              'you owe ${taka(store.totalIOwe)}.');
    }
    if (has(['mash', 'month', 'মাস'])) {
      return AiCommandResult(
          reply: 'This month so far: ${taka(store.monthTotal)}.');
    }
    if (has(['ajke', 'today', 'আজকে', 'khoroch', 'expense'])) {
      return AiCommandResult(reply: 'Today so far: ${taka(store.todayTotal)}.');
    }
  }

  // A plain expense/debt statement.
  final entries = parseLocallyAll(trimmed);
  if (entries.isNotEmpty) {
    final summary = entries.length == 1
        ? 'Add ${entries.single.note} (${taka(entries.single.amount)})'
        : 'Add ${entries.length} entries';
    return AiCommandResult(actions: [
      AiAction(
        type: 'add_entries',
        args: {
          'entries': [for (final e in entries) _entryToMap(e)]
        },
        summary: summary,
      ),
    ]);
  }

  return const AiCommandResult(
      reply: 'I did not understand that. Try "cha 50", '
          '"last khoroch delete koro", or "budget 8000 kore dao".');
}

/// Longest unsettled-debt person name appearing in [lowerText].
String? _matchDebtPerson(Store store, String lowerText) {
  String? best;
  for (final d in store.unsettledDebts) {
    final name = d.person.trim();
    if (name.isEmpty) continue;
    if (lowerText.contains(name.toLowerCase()) &&
        (best == null || name.length > best.length)) {
      best = name;
    }
  }
  return best;
}

double? _lastNumberIn(String lowerText) {
  final matches = RegExp(r'\d+(?:\.\d+)?').allMatches(lowerText).toList();
  if (matches.isEmpty) return null;
  var value = double.tryParse(matches.last.group(0)!);
  if (value == null) return null;
  final after = lowerText.substring(matches.last.end).trimLeft();
  if (after.startsWith('hajar') ||
      after.startsWith('হাজার') ||
      after.startsWith('thousand') ||
      RegExp(r'^k(?![a-z])').hasMatch(after)) {
    value *= 1000;
  }
  return value;
}

double? _amountOf(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) {
    return double.tryParse(value.replaceAll(RegExp(r'[,\s]|taka|tk|৳'), ''));
  }
  return null;
}

String? _stringOf(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty || s == 'null' ? null : s;
}

/// Entries carried by an add_entries action, so the UI can show
/// them in the editable review card before anything is saved.
List<ParsedEntry> entriesFromAiAction(AiAction action) {
  if (action.type != 'add_entries') return const [];
  final raw = action.args['entries'];
  final maps = <Map<dynamic, dynamic>>[];
  if (raw is List) {
    for (final e in raw) {
      if (e is Map) maps.add(e);
    }
  } else if (action.args['amount'] != null) {
    maps.add(action.args);
  }
  return [
    for (final map in maps)
      if (_parsedEntryFromMap(map) case final entry?) entry,
  ];
}
