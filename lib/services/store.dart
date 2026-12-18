// ignore_for_file: type=lint, deprecated_member_use
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';
import 'l10n.dart';
import 'parser.dart';

/// Everything lives on the phone. No account, no bank login —
/// logging works offline, always.
class Store extends ChangeNotifier {
  static const _expensesKey = 'expenses_v1';
  static const _debtsKey = 'debts_v2';
  static const _categoriesKey = 'categories_v2';
  static const _groqKey = 'groq_api_key';
  static const _groqModelKey = 'groq_model';
  static const _budgetKey = 'monthly_budget';
  static const _themeKey = 'theme_mode';
  static const _languageKey = 'app_language';
  static const _nameKey = 'user_name';
  static const _profilePicKey = 'profile_pic_b64';
  static const _profilePicCropKey = 'profile_pic_crop';
  // v6: fresh key so everyone who never saw the landing (incl.
  // restored backups carrying the old flag) sees it once, with Skip.
  static const _onboardedKey = 'onboarded_v6_landing';
  static const _pinHashKey = 'app_pin_hash';
  static const _pinSaltKey = 'app_pin_salt';
  static const _lockTimeoutKey = 'lock_timeout_minutes';
  static const _secQuestionKey = 'security_question';
  static const _secAnswerHashKey = 'security_answer_hash';
  static const _secAnswerSaltKey = 'security_answer_salt';

  List<Expense> expenses = [];
  List<Debt> debts = [];
  List<CategoryDef> categories = List.of(builtinCategories);
  String groqApiKey = '';

  /// Last Groq model that actually answered for this key, so the
  /// next call can try it first instead of rediscovering it.
  String groqModel = '';
  double monthlyBudget = 0;
  ThemeMode themeMode = ThemeMode.system;
  AppLanguage language = AppLanguage.english;
  String userName = 'Salman';
  String profilePicBase64 = '';
  double profilePicScale = 1;
  double profilePicDx = 0;
  double profilePicDy = 0;
  bool onboarded = false;
  String _pinHash = '';
  String _pinSalt = '';
  bool get pinSet => _pinHash.isNotEmpty;

  /// Minutes in background before re-locking: 0 = immediately,
  /// 1 (default), or 5. Unlocking once stays unlocked while
  /// the app is in use.
  int lockTimeoutMinutes = 1;
  String securityQuestion = '';
  String _secAnswerHash = '';
  String _secAnswerSalt = '';
  bool get hasSecurityQuestion =>
      securityQuestion.isNotEmpty && _secAnswerHash.isNotEmpty;
  bool loaded = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawExpenses = prefs.getString(_expensesKey);
    if (rawExpenses != null && rawExpenses.isNotEmpty) {
      try {
        expenses = Expense.decodeList(rawExpenses);
      } catch (_) {
        expenses = [];
      }
    }
    final rawDebts = prefs.getString(_debtsKey);
    if (rawDebts != null && rawDebts.isNotEmpty) {
      try {
        debts = Debt.decodeList(rawDebts);
      } catch (_) {
        debts = [];
      }
    }
    final rawCats = prefs.getString(_categoriesKey);
    if (rawCats != null && rawCats.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCats) as List<dynamic>;
        final saved = decoded
            .map((e) => CategoryDef.fromJson(e as Map<String, dynamic>))
            .toList();
        if (saved.isNotEmpty) {
          // v10 palette: remap saved category inks from older
          // palettes into the chart colours.
          categories = [
            for (var i = 0; i < saved.length; i++)
              saved[i].copyWith(
                inkValue: builtinCategories
                        .where((b) => b.id == saved[i].id)
                        .map((b) => b.inkValue)
                        .firstOrNull ??
                    (categoryInkPalette.contains(saved[i].inkValue)
                        ? saved[i].inkValue
                        : categoryInkPalette[i % categoryInkPalette.length]),
              ),
          ];
          // Merge in built-ins added by newer versions (Salary/Gift).
          for (final b in builtinCategories) {
            if (!categories.any((c) => c.id == b.id)) {
              final other = categories.indexWhere((c) => c.id == 'other');
              if (other >= 0 && b.id != 'other') {
                categories = [
                  ...categories.sublist(0, other),
                  b,
                  ...categories.sublist(other),
                ];
              } else {
                categories = [...categories, b];
              }
            }
          }
        }
      } catch (_) {}
    }
    groqApiKey = prefs.getString(_groqKey) ?? '';
    groqModel = prefs.getString(_groqModelKey) ?? '';
    monthlyBudget = prefs.getDouble(_budgetKey) ?? 0;
    userName = prefs.getString(_nameKey)?.trim().isNotEmpty == true
        ? prefs.getString(_nameKey)!.trim()
        : 'Salman';
    profilePicBase64 = prefs.getString(_profilePicKey) ?? '';
    final crop = (prefs.getString(_profilePicCropKey) ?? '').split(',');
    if (crop.length == 3) {
      profilePicScale = double.tryParse(crop[0]) ?? 1;
      profilePicDx = double.tryParse(crop[1]) ?? 0;
      profilePicDy = double.tryParse(crop[2]) ?? 0;
    }
    onboarded = prefs.getBool(_onboardedKey) ?? false;
    _pinHash = prefs.getString(_pinHashKey) ?? '';
    _pinSalt = prefs.getString(_pinSaltKey) ?? '';
    lockTimeoutMinutes = prefs.getInt(_lockTimeoutKey) ?? 1;
    securityQuestion = prefs.getString(_secQuestionKey) ?? '';
    _secAnswerHash = prefs.getString(_secAnswerHashKey) ?? '';
    _secAnswerSalt = prefs.getString(_secAnswerSaltKey) ?? '';
    language = prefs.getString(_languageKey) == 'bangla'
        ? AppLanguage.bangla
        : AppLanguage.english;
    L10n.current = language;
    themeMode = switch (prefs.getString(_themeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _sortAll();
    await _writeWidgetSummary(prefs);
    loaded = true;
    notifyListeners();
  }

  CategoryDef categoryById(String id) => categories.firstWhere(
        (c) => c.id == id,
        orElse: () => categories.lastWhere(
          (c) => c.id == 'other',
          orElse: () => builtinCategories.last,
        ),
      );

  void _sortAll() {
    expenses.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      return b.createdAt.compareTo(a.createdAt);
    });
    debts.sort((a, b) {
      if (a.settled != b.settled) return a.settled ? 1 : -1;
      return b.createdAt.compareTo(a.createdAt);
    });
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_expensesKey, Expense.encodeList(expenses));
    await prefs.setString(_debtsKey, Debt.encodeList(debts));
    await prefs.setString(
        _categoriesKey, jsonEncode(categories.map((c) => c.toJson()).toList()));
    await _writeWidgetSummary(prefs);
  }

  /// Launcher widget summary (native provider reads these keys
  /// from FlutterSharedPreferences as flutter.widget_*).
  Future<void> _writeWidgetSummary(SharedPreferences prefs) async {
    final left = monthlyBudget - monthTotal;
    await prefs.setString('widget_label',
        (monthlyBudget > 0 ? 'LEFT TO SPEND' : 'SPENT THIS MONTH').tr);
    await prefs.setString(
        'widget_left', taka(monthlyBudget > 0 ? left : monthSpent));
    await prefs.setString('widget_today', taka(todayTotal));
  }

  Future<void> addExpense(Expense e) async {
    expenses = [e, ...expenses];
    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> updateExpense(Expense e) async {
    expenses = [for (final x in expenses) x.id == e.id ? e : x];
    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> removeExpense(String id) async {
    expenses = expenses.where((x) => x.id != id).toList();
    notifyListeners();
    await _persist();
  }

  Future<void> addDebt(Debt d) async {
    debts = [d, ...debts];
    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> updateDebt(Debt d) async {
    debts = [for (final x in debts) x.id == d.id ? d : x];
    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> removeDebt(String id) async {
    debts = debts.where((x) => x.id != id).toList();
    notifyListeners();
    await _persist();
  }

  /// Creates the category if the AI/user asked for a new one and
  /// returns its id. Existing labels match case-insensitively.
  Future<String> ensureCategory(String? label, String? iconName) async {
    if (label == null || label.trim().isEmpty) return 'other';
    final clean = label.trim();
    for (final c in categories) {
      if (c.label.toLowerCase() == clean.toLowerCase()) return c.id;
    }
    var id = slugifyCategory(clean);
    if (categories.any((c) => c.id == id)) {
      id = '$id-${DateTime.now().millisecondsSinceEpoch % 10000}';
    }
    final ink =
        categoryInkPalette[categories.length % categoryInkPalette.length];
    final created = CategoryDef(
      id: id,
      label: clean,
      iconName: iconName ?? 'receipt',
      inkValue: ink,
    );
    // Keep "Other" last.
    final otherIndex = categories.indexWhere((c) => c.id == 'other');
    if (otherIndex >= 0) {
      categories = [
        ...categories.sublist(0, otherIndex),
        created,
        ...categories.sublist(otherIndex),
      ];
    } else {
      categories = [...categories, created];
    }
    notifyListeners();
    await _persist();
    return id;
  }

  Future<void> saveCategory(CategoryDef c) async {
    final i = categories.indexWhere((x) => x.id == c.id);
    if (i >= 0) {
      categories = [...categories]..[i] = c;
    } else {
      categories = [...categories, c];
    }
    notifyListeners();
    await _persist();
  }

  Future<void> deleteCategory(String id) async {
    if (id == 'other') return;
    categories = categories.where((c) => c.id != id).toList();
    expenses = [
      for (final e in expenses)
        e.categoryId == id ? e.copyWith(categoryId: 'other') : e,
    ];
    notifyListeners();
    await _persist();
  }

  /// Turns understood entries into saved expenses/debts.
  /// Returns what was created, for the undo toast.
  Future<({List<Expense> expenses, List<Debt> debts})> addEntries(
      List<ParsedEntry> entries) async {
    final createdExpenses = <Expense>[];
    final createdDebts = <Debt>[];
    for (final entry in entries) {
      final now = DateTime.now();
      if (entry.kind == EntryKind.debt) {
        final debt = Debt(
          id: 'd${now.microsecondsSinceEpoch}${createdDebts.length}',
          person: (entry.person?.trim().isNotEmpty == true)
              ? entry.person!.trim()
              : 'Someone',
          amount: entry.amount,
          direction: entry.direction ?? DebtDirection.owedToMe,
          note: entry.note,
          date: entry.date,
          createdAt: now,
        );
        debts = [debt, ...debts];
        createdDebts.add(debt);
      } else {
        var categoryId = entry.categoryId;
        if (!categories.any((c) => c.id == categoryId)) {
          categoryId = await ensureCategory(
            entry.newCategoryLabel ?? entry.note,
            entry.newCategoryIcon,
          );
        }
        final expense = Expense(
          id: 'e${now.microsecondsSinceEpoch}${createdExpenses.length}',
          amount: entry.amount,
          categoryId: categoryId,
          note: entry.note,
          date: entry.date,
          createdAt: now,
          wallet: entry.wallet,
          isIncome: entry.isIncome,
          isTransfer: entry.isTransfer,
          counterWallet: entry.counterWallet,
        );
        expenses = [expense, ...expenses];
        createdExpenses.add(expense);
      }
    }
    _sortAll();
    notifyListeners();
    await _persist();
    return (expenses: createdExpenses, debts: createdDebts);
  }

  Future<void> setGroqKey(String key) async {
    final previous = groqApiKey;
    groqApiKey = key.trim().replaceAll(RegExp(r'[\s"\x27]'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_groqKey, groqApiKey);
    // A different key may have different model access — forget the
    // remembered model. Saving the same key (or the first key,
    // whose model a test just discovered) keeps it.
    if (previous.isNotEmpty && previous != groqApiKey && groqModel.isNotEmpty) {
      groqModel = '';
      await prefs.remove(_groqModelKey);
    }
    notifyListeners();
  }

  /// Remembers the Groq model that worked. No-op when unchanged,
  /// so wiring it to every successful call costs nothing.
  Future<void> setGroqModel(String model) async {
    final clean = model.trim();
    if (clean == groqModel) return;
    groqModel = clean;
    final prefs = await SharedPreferences.getInstance();
    if (clean.isEmpty) {
      await prefs.remove(_groqModelKey);
    } else {
      await prefs.setString(_groqModelKey, clean);
    }
    notifyListeners();
  }

  Future<void> setBudget(double value) async {
    monthlyBudget = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_budgetKey, value);
    notifyListeners();
  }

  Future<void> setUserName(String name) async {
    userName = name.trim().isEmpty ? 'Salman' : name.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, userName);
    notifyListeners();
  }

  Future<void> setProfilePic(String base64) async {
    profilePicBase64 = base64;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (base64.isEmpty) {
      await prefs.remove(_profilePicKey);
    } else {
      await prefs.setString(_profilePicKey, base64);
    }
  }

  Future<void> setProfilePicCrop(double scale, double dx, double dy) async {
    profilePicScale = scale.clamp(1, 2.5);
    profilePicDx = dx.clamp(-1, 1);
    profilePicDy = dy.clamp(-1, 1);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profilePicCropKey,
        '$profilePicScale,$profilePicDx,$profilePicDy');
  }

  Future<void> completeOnboarding(String name) async {
    await setUserName(name);
    onboarded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardedKey, true);
    notifyListeners();
  }

  Future<void> replayOnboarding() async {
    onboarded = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardedKey, false);
    notifyListeners();
  }

  String _hashPin(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin:khoroch')).toString();

  /// PIN is stored hashed with a salt, never plain.
  Future<void> setPin(String pin) async {
    _pinSalt = DateTime.now().microsecondsSinceEpoch.toString();
    _pinHash = _hashPin(pin, _pinSalt);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinHashKey, _pinHash);
    await prefs.setString(_pinSaltKey, _pinSalt);
    notifyListeners();
  }

  Future<void> removePin() async {
    _pinHash = '';
    _pinSalt = '';
    securityQuestion = '';
    _secAnswerHash = '';
    _secAnswerSalt = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pinHashKey);
    await prefs.remove(_pinSaltKey);
    await prefs.remove(_secQuestionKey);
    await prefs.remove(_secAnswerHashKey);
    await prefs.remove(_secAnswerSaltKey);
    notifyListeners();
  }

  bool verifyPin(String pin) => pinSet && _hashPin(pin, _pinSalt) == _pinHash;

  Future<void> setLockTimeoutMinutes(int minutes) async {
    lockTimeoutMinutes = minutes;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lockTimeoutKey, minutes);
    notifyListeners();
  }

  static String normalizeAnswer(String a) =>
      a.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Security question for forgot-PIN recovery. The answer is
  /// stored hashed with a salt, never plain; checking is
  /// case-insensitive and ignores extra spaces.
  Future<void> setSecurityQuestion(String question, String answer) async {
    securityQuestion = question.trim();
    _secAnswerSalt = DateTime.now().microsecondsSinceEpoch.toString();
    _secAnswerHash = _hashPin(normalizeAnswer(answer), _secAnswerSalt);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_secQuestionKey, securityQuestion);
    await prefs.setString(_secAnswerHashKey, _secAnswerHash);
    await prefs.setString(_secAnswerSaltKey, _secAnswerSalt);
    notifyListeners();
  }

  bool verifySecurityAnswer(String answer) =>
      hasSecurityQuestion &&
      _hashPin(normalizeAnswer(answer), _secAnswerSalt) == _secAnswerHash;

  Future<void> setLanguage(AppLanguage lang) async {
    language = lang;
    L10n.current = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, lang.name);
    await _writeWidgetSummary(prefs);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
    notifyListeners();
  }

  // ---- helpers the AI command layer leans on ----

  /// Most recently added expense (by creation time, not by the
  /// date it belongs to and not pinned order) — "last khoroch".
  Expense? get lastExpense {
    Expense? latest;
    for (final e in expenses) {
      if (latest == null ||
          e.createdAt.isAfter(latest.createdAt) ||
          (e.createdAt.isAtSameMomentAs(latest.createdAt) &&
              e.date.isAfter(latest.date))) {
        latest = e;
      }
    }
    return latest;
  }

  Expense? expenseById(String id) {
    for (final e in expenses) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<Debt> get unsettledDebts => debts.where((d) => !d.settled).toList();

  /// Settles every unsettled debt for [person], matching the name
  /// case-insensitively. No-op when nothing matches.
  Future<void> settleDebtsForPerson(String person) async {
    final target = person.trim().toLowerCase();
    if (target.isEmpty) return;
    final now = DateTime.now();
    var changed = false;
    final updated = <Debt>[];
    for (final d in debts) {
      if (!d.settled && d.person.trim().toLowerCase() == target) {
        changed = true;
        updated.add(d.copyWith(settled: true, settledAt: now));
      } else {
        updated.add(d);
      }
    }
    if (!changed) return;
    debts = updated;
    _sortAll();
    notifyListeners();
    await _persist();
  }

  /// Unique recent expense notes, newest first — autocomplete and
  /// title-style hints for the AI.
  List<String> get recentNotes {
    final sorted = [...expenses]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final seen = <String>{};
    final notes = <String>[];
    for (final e in sorted) {
      final note = e.note.trim();
      if (note.isEmpty) continue;
      if (seen.add(note.toLowerCase())) notes.add(note);
      if (notes.length >= 40) break;
    }
    return notes;
  }

  /// How often each category is actually used.
  Map<String, int> get categoryUseCounts {
    final counts = <String, int>{};
    for (final e in expenses) {
      counts[e.categoryId] = (counts[e.categoryId] ?? 0) + 1;
    }
    return counts;
  }

  // ---- numbers the dashboard answers with ----

  double totalOn(DateTime day) => expenses
      .where((e) =>
          !e.isTransfer &&
          e.date.year == day.year &&
          e.date.month == day.month &&
          e.date.day == day.day)
      .fold(0, (sum, e) => sum + (e.isIncome ? -e.amount : e.amount));

  double get todayTotal => totalOn(DateTime.now());

  double monthTotalOf(DateTime month) => expenses
      .where((e) =>
          !e.isTransfer &&
          e.date.year == month.year &&
          e.date.month == month.month)
      .fold(0, (sum, e) => sum + (e.isIncome ? -e.amount : e.amount));

  double get monthTotal => monthTotalOf(DateTime.now());

  /// Income received this month (positive number).
  double get monthIncome {
    final now = DateTime.now();
    return expenses
        .where((e) =>
            e.isIncome &&
            !e.isTransfer &&
            e.date.year == now.year &&
            e.date.month == now.month)
        .fold(0, (sum, e) => sum + e.amount);
  }

  /// Money actually spent this month (income excluded).
  double get monthSpent => monthTotal + monthIncome;

  double get lastMonthTotal {
    final now = DateTime.now();
    return monthTotalOf(DateTime(now.year, now.month - 1));
  }

  List<MapEntry<String, double>> monthByCategoryOf(DateTime month) {
    final map = <String, double>{};
    for (final e in expenses) {
      if (!e.isIncome &&
          !e.isTransfer &&
          e.date.year == month.year &&
          e.date.month == month.month) {
        map[e.categoryId] = (map[e.categoryId] ?? 0) + e.amount;
      }
    }
    return map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  List<MapEntry<String, double>> get monthByCategory =>
      monthByCategoryOf(DateTime.now());

  /// Last 7 days, oldest first — for the week chart.
  List<({DateTime day, double total})> get last7Days {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (var i = 6; i >= 0; i--)
        (
          day: today.subtract(Duration(days: i)),
          total: totalOn(today.subtract(Duration(days: i))),
        ),
    ];
  }

  /// PocketGuard's one good idea: what is safe to spend per day
  /// for the rest of the month. Null when no budget is set.
  double? get safeToSpendPerDay {
    if (monthlyBudget <= 0) return null;
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = daysInMonth - now.day + 1;
    final left = monthlyBudget - monthTotal;
    return left <= 0 ? 0 : left / daysLeft;
  }

  /// Budget pace: fraction of budget spent vs fraction of month gone.
  /// >0 means spending faster than the month is passing.
  double get budgetPaceDelta {
    if (monthlyBudget <= 0) return 0;
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    return (monthTotal / monthlyBudget) - (now.day / daysInMonth);
  }

  double get dailyAverageThisMonth {
    final now = DateTime.now();
    return monthTotal / now.day;
  }

  Expense? get biggestThisMonth {
    final now = DateTime.now();
    Expense? best;
    for (final e in expenses) {
      if (!e.isIncome &&
          !e.isTransfer &&
          e.date.year == now.year &&
          e.date.month == now.month) {
        if (best == null || e.amount > best.amount) best = e;
      }
    }
    return best;
  }

  /// Recurring detection (Copilot/Monarch style): same note seen
  /// at least 3 times across different days.
  List<({String note, int count, double typical})> get recurring {
    final byNote = <String, List<Expense>>{};
    for (final e in expenses) {
      byNote.putIfAbsent(e.note.toLowerCase(), () => []).add(e);
    }
    final out = <({String note, int count, double typical})>[];
    for (final entry in byNote.entries) {
      final days = entry.value
          .map((e) => '${e.date.year}-${e.date.month}-${e.date.day}')
          .toSet();
      if (entry.value.length >= 3 && days.length >= 3) {
        final amounts = entry.value.map((e) => e.amount).toList()..sort();
        out.add((
          note: entry.value.first.note,
          count: entry.value.length,
          typical: amounts[amounts.length ~/ 2],
        ));
      }
    }
    out.sort((a, b) => b.count.compareTo(a.count));
    return out;
  }

  double get totalOwedToMe => debts
      .where((d) => !d.settled && d.direction == DebtDirection.owedToMe)
      .fold(0, (sum, d) => sum + d.amount);

  double get totalIOwe => debts
      .where((d) => !d.settled && d.direction == DebtDirection.iOwe)
      .fold(0, (sum, d) => sum + d.amount);

  Future<void> setCategoryLimit(String id, double limit) async {
    categories = [
      for (final c in categories)
        c.id == id ? c.copyWith(monthlyLimit: limit) : c
    ];
    notifyListeners();
    await _persist();
  }

  Future<void> archiveCategory(String id) async {
    categories = [
      for (final c in categories) c.id == id ? c.copyWith(archived: true) : c
    ];
    notifyListeners();
    await _persist();
  }

  /// Calm recovery plan when over budget (never shame).
  String? get recoveryPlan {
    if (monthlyBudget <= 0) return null;
    final left = monthlyBudget - monthTotal;
    if (left >= 0) return null;
    final now = DateTime.now();
    final daysLeft = DateTime(now.year, now.month + 1, 0).day - now.day + 1;
    return 'Over by ${taka(-left)} — keep the next $daysLeft days light and you are back on track.';
  }

  /// Partial settle (v10.3.1): pay/receive PART of what is owed,
  /// either direction. Only debts matching [person] AND
  /// [direction] (when given) are reduced, oldest first; a
  /// settled record keeps the amount actually paid/received.
  /// Returns the amount applied (clamped to the open total).
  Future<double> settlePartial(String person, double pay,
      {DebtDirection? direction}) async {
    if (pay <= 0) return 0;
    final target = person.trim().toLowerCase();
    final openTotal = debts
        .where((d) =>
            !d.settled &&
            d.person.trim().toLowerCase() == target &&
            (direction == null || d.direction == direction))
        .fold<double>(0, (sum, d) => sum + d.amount);
    if (openTotal <= 0) return 0;
    final applied = pay > openTotal ? openTotal : pay;
    var remaining = applied;
    final now = DateTime.now();
    final out = <Debt>[];
    DebtDirection? dir = direction;
    for (final d in debts) {
      if (!d.settled &&
          d.person.trim().toLowerCase() == target &&
          (direction == null || d.direction == direction) &&
          remaining > 0) {
        dir ??= d.direction;
        if (d.amount <= remaining) {
          remaining -= d.amount;
          out.add(d.copyWith(settled: true, settledAt: now));
        } else {
          out.add(d.copyWith(amount: d.amount - remaining));
          remaining = 0;
        }
      } else {
        out.add(d);
      }
    }
    if (dir != null) {
      out.insert(
          0,
          Debt(
              id: 's${now.microsecondsSinceEpoch}',
              person: person,
              amount: applied,
              direction: dir,
              note: 'Partial settlement',
              date: now,
              createdAt: now,
              settled: true,
              settledAt: now));
    }
    debts = out;
    _sortAll();
    notifyListeners();
    await _persist();
    return applied;
  }

  String exportCsv() {
    String cell(String s) => '"${s.replaceAll('"', '""')}"';
    final buf = StringBuffer('date,note,category,type,wallet,amount\n');
    final sorted = [...expenses]..sort((a, b) => a.date.compareTo(b.date));
    for (final e in sorted) {
      final type =
          e.isTransfer ? 'transfer' : (e.isIncome ? 'income' : 'expense');
      buf.writeln(
          '${e.date.toIso8601String().substring(0, 10)},${cell(e.note)},${cell(categoryById(e.categoryId).label)},$type,${cell(e.wallet)},${e.amount.round()}');
    }
    buf.writeln('\nperson,direction,amount,settled,note');
    for (final d in debts) {
      buf.writeln(
          '${cell(d.person)},${d.direction == DebtDirection.owedToMe ? 'owes me' : 'I owe'},${d.amount.round()},${d.settled},${cell(d.note)}');
    }
    return buf.toString();
  }

  /// Full backup (v10.3.6): everything needed to move to a new
  /// phone — entries, debts, categories, budget, name, language,
  /// theme. Secrets never leave the phone: no PIN, no security
  /// answer, no Groq key in the backup.
  String exportBackup() => jsonEncode({
        'app': 'baksho',
        'format': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'debts': debts.map((d) => d.toJson()).toList(),
        'categories': categories.map((c) => c.toJson()).toList(),
        'monthlyBudget': monthlyBudget,
        'userName': userName,
        'language': language.name,
        'themeMode': themeMode.name,
      });

  /// Parse + validate a backup without touching current data.
  /// Throws [FormatException] on anything that is not a Baksho
  /// backup, so a wrong paste can never wipe the ledger.
  ({int expenses, int debts}) previewBackup(String raw) {
    final b = _decodeBackup(raw);
    return (expenses: b.expenses.length, debts: b.debts.length);
  }

  ({
    List<Expense> expenses,
    List<Debt> debts,
    List<CategoryDef> categories,
    double monthlyBudget,
    String userName,
    AppLanguage language,
    ThemeMode themeMode,
  }) _decodeBackup(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw.trim());
    } catch (_) {
      throw const FormatException('not json');
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['app'] != 'baksho' ||
        decoded['format'] != 1 ||
        decoded['expenses'] is! List ||
        decoded['debts'] is! List) {
      throw const FormatException('not a baksho backup');
    }
    try {
      final cats = decoded['categories'] is List
          ? (decoded['categories'] as List)
              .map((e) => CategoryDef.fromJson(e as Map<String, dynamic>))
              .toList()
          : <CategoryDef>[];
      return (
        expenses: (decoded['expenses'] as List)
            .map((e) => Expense.fromJson(e as Map<String, dynamic>))
            .toList(),
        debts: (decoded['debts'] as List)
            .map((e) => Debt.fromJson(e as Map<String, dynamic>))
            .toList(),
        categories: cats.isEmpty ? List.of(builtinCategories) : cats,
        monthlyBudget: (decoded['monthlyBudget'] as num?)?.toDouble() ?? 0,
        userName: (decoded['userName'] as String?)?.trim().isNotEmpty == true
            ? (decoded['userName'] as String).trim()
            : userName,
        language: decoded['language'] == 'bangla'
            ? AppLanguage.bangla
            : AppLanguage.english,
        themeMode: switch (decoded['themeMode']) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
      );
    } catch (e) {
      if (e is FormatException) rethrow;
      throw const FormatException('backup entries unreadable');
    }
  }

  /// Replace current data with a validated backup. Returns the
  /// previous state as a backup string so the caller can offer
  /// Undo. PIN / security question / Groq key stay untouched.
  Future<String> restoreBackup(String raw) async {
    final previous = exportBackup();
    final b = _decodeBackup(raw);
    expenses = b.expenses;
    debts = b.debts;
    categories = b.categories;
    monthlyBudget = b.monthlyBudget;
    userName = b.userName;
    language = b.language;
    L10n.current = language;
    themeMode = b.themeMode;
    _sortAll();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_budgetKey, monthlyBudget);
    await prefs.setString(_nameKey, userName);
    await prefs.setString(_languageKey, language.name);
    await prefs.setString(_themeKey, themeMode.name);
    await _persist();
    return previous;
  }
}
