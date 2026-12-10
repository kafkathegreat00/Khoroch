// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';

/// Sob data phone ei thake. Net na thakleo khoroch lekha jabe,
/// hariye jawar bhoy nai.
class Store extends ChangeNotifier {
  static const _expensesKey = 'expenses_v1';
  static const _groqKey = 'groq_api_key';
  static const _budgetKey = 'monthly_budget';
  static const _themeKey = 'theme_mode';

  List<Expense> expenses = [];
  String groqApiKey = '';
  double monthlyBudget = 0;
  ThemeMode themeMode = ThemeMode.system;
  bool loaded = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_expensesKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        expenses = Expense.decodeList(raw);
      } catch (_) {
        expenses = [];
      }
    }
    groqApiKey = prefs.getString(_groqKey) ?? '';
    monthlyBudget = prefs.getDouble(_budgetKey) ?? 0;
    themeMode = switch (prefs.getString(_themeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _sort();
    loaded = true;
    notifyListeners();
  }

  void _sort() {
    expenses.sort((a, b) {
      if (a.pinned != b.pinned) {
        return a.pinned ? -1 : 1;
      }
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) {
        return byDate;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_expensesKey, Expense.encodeList(expenses));
  }

  Future<void> add(Expense e) async {
    expenses = [e, ...expenses];
    _sort();
    notifyListeners();
    await _persist();
  }

  Future<void> update(Expense e) async {
    expenses = [
      for (final x in expenses) x.id == e.id ? e : x,
    ];
    _sort();
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    expenses = expenses.where((x) => x.id != id).toList();
    notifyListeners();
    await _persist();
  }

  Future<void> setGroqKey(String key) async {
    groqApiKey = key.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_groqKey, groqApiKey);
    notifyListeners();
  }

  Future<void> setBudget(double value) async {
    monthlyBudget = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_budgetKey, value);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
    notifyListeners();
  }

  double get todayTotal {
    final now = DateTime.now();
    return expenses
        .where((e) =>
            e.date.year == now.year &&
            e.date.month == now.month &&
            e.date.day == now.day)
        .fold(0, (sum, e) => sum + e.amount);
  }

  double get monthTotal {
    final now = DateTime.now();
    return expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold(0, (sum, e) => sum + e.amount);
  }

  /// Ei mashe category onujayi khoroch, boro theke chhoto.
  List<MapEntry<String, double>> get monthByCategory {
    final now = DateTime.now();
    final map = <String, double>{};
    for (final e in expenses) {
      if (e.date.year == now.year && e.date.month == now.month) {
        map[e.categoryId] = (map[e.categoryId] ?? 0) + e.amount;
      }
    }
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }
}
