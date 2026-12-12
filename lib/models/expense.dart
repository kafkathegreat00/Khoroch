// ignore_for_file: type=lint, deprecated_member_use
import 'dart:convert';

import 'package:flutter/material.dart';
import '../services/l10n.dart';
import '../theme/design_tokens.dart';
import '../widgets/app_icons.dart';

/// A category has its own ink colour — colour is how you recognise
/// it, not decoration. Built-ins ship with the app; the AI and the
/// user can add more (e.g. "Cigarettes") and they persist.
class CategoryDef {
  final String id;
  final String label;
  final String iconName;
  final int inkValue;
  final bool builtin;
  final double monthlyLimit;
  final bool archived;

  const CategoryDef({
    required this.id,
    required this.label,
    required this.iconName,
    required this.inkValue,
    this.builtin = false,
    this.monthlyLimit = 0,
    this.archived = false,
  });

  Color get ink => Color(inkValue);
  IconData get icon => iconForCategory(iconName);

  CategoryDef copyWith(
          {String? label,
          String? iconName,
          int? inkValue,
          double? monthlyLimit,
          bool? archived}) =>
      CategoryDef(
        id: id,
        label: label ?? this.label,
        iconName: iconName ?? this.iconName,
        inkValue: inkValue ?? this.inkValue,
        builtin: builtin,
        monthlyLimit: monthlyLimit ?? this.monthlyLimit,
        archived: archived ?? this.archived,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'iconName': iconName,
        'inkValue': inkValue,
        'builtin': builtin,
        'monthlyLimit': monthlyLimit,
        'archived': archived,
      };

  factory CategoryDef.fromJson(Map<String, dynamic> j) => CategoryDef(
        id: j['id'] as String,
        label: j['label'] as String? ?? 'Other',
        iconName: j['iconName'] as String? ?? 'receipt',
        inkValue: (j['inkValue'] as num?)?.toInt() ?? DTCategoryInk.study,
        builtin: j['builtin'] as bool? ?? false,
        monthlyLimit: (j['monthlyLimit'] as num?)?.toDouble() ?? 0,
        archived: j['archived'] as bool? ?? false,
      );
}

IconData iconForName(String name) => iconForCategory(name);

const builtinCategories = <CategoryDef>[
  CategoryDef(
      id: 'transport',
      label: 'Transport',
      iconName: 'transport',
      inkValue: DTCategoryInk.transport,
      builtin: true),
  CategoryDef(
      id: 'food',
      label: 'Food',
      iconName: 'food',
      inkValue: DTCategoryInk.food,
      builtin: true),
  CategoryDef(
      id: 'groceries',
      label: 'Groceries',
      iconName: 'groceries',
      inkValue: DTCategoryInk.groceries,
      builtin: true),
  CategoryDef(
      id: 'home',
      label: 'Home',
      iconName: 'home',
      inkValue: DTCategoryInk.home,
      builtin: true),
  CategoryDef(
      id: 'mobile',
      label: 'Mobile',
      iconName: 'mobile',
      inkValue: DTCategoryInk.mobile,
      builtin: true),
  CategoryDef(
      id: 'study',
      label: 'Study',
      iconName: 'study',
      inkValue: DTCategoryInk.study,
      builtin: true),
  CategoryDef(
      id: 'health',
      label: 'Health',
      iconName: 'health',
      inkValue: DTCategoryInk.health,
      builtin: true),
  CategoryDef(
      id: 'gaming',
      label: 'Gaming',
      iconName: 'gaming',
      inkValue: DTCategoryInk.gaming,
      builtin: true),
  CategoryDef(
      id: 'hangout',
      label: 'Hangout',
      iconName: 'hangout',
      inkValue: DTCategoryInk.hangout,
      builtin: true),
  CategoryDef(
      id: 'salary',
      label: 'Salary',
      iconName: 'work',
      inkValue: DTCategoryInk.salary,
      builtin: true),
  CategoryDef(
      id: 'gift',
      label: 'Gift',
      iconName: 'gift',
      inkValue: DTCategoryInk.gift,
      builtin: true),
  CategoryDef(
      id: 'other',
      label: 'Other',
      iconName: 'receipt',
      inkValue: DTCategoryInk.other,
      builtin: true),
];

/// Ink palette handed out to AI/user-created categories.
/// Categorical, equal prominence, no blue, never the coral CTA colour.
const categoryInkPalette = DTCategoryInk.palette;

/// All major Bangladesh wallets (Salman, 2026-12-12): cash, the
/// big MFS (bKash, Nagad, Rocket, Upay, Tap, CellFin, mCash,
/// OK Wallet, SureCash), bank account and card.
const walletOptions = <String>[
  'Cash',
  'bKash',
  'Nagad',
  'Rocket',
  'Upay',
  'Tap',
  'CellFin',
  'mCash',
  'OK Wallet',
  'SureCash',
  'Bank',
  'Card',
];

String slugifyCategory(String label) {
  final s = label
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return s.isEmpty ? 'other' : s;
}

class Expense {
  final String id;
  final double amount;
  final String categoryId;
  final String note;
  final DateTime date;
  final DateTime createdAt;
  final bool pinned;

  /// Cash / bKash / Bank — the local wallet model.
  final String wallet;

  /// Income entries add money back: totals count them negative,
  /// category spend ignores them, rows show +amount in sage.
  final bool isIncome;
  final bool isTransfer;
  final String? counterWallet;

  const Expense({
    required this.id,
    required this.amount,
    required this.categoryId,
    required this.note,
    required this.date,
    required this.createdAt,
    this.pinned = false,
    this.wallet = 'Cash',
    this.isIncome = false,
    this.isTransfer = false,
    this.counterWallet,
  });

  Expense copyWith({
    double? amount,
    String? categoryId,
    String? note,
    DateTime? date,
    bool? pinned,
    String? wallet,
    bool? isIncome,
    bool? isTransfer,
    String? counterWallet,
  }) =>
      Expense(
        id: id,
        amount: amount ?? this.amount,
        categoryId: categoryId ?? this.categoryId,
        note: note ?? this.note,
        date: date ?? this.date,
        createdAt: createdAt,
        pinned: pinned ?? this.pinned,
        wallet: wallet ?? this.wallet,
        isIncome: isIncome ?? this.isIncome,
        isTransfer: isTransfer ?? this.isTransfer,
        counterWallet: counterWallet ?? this.counterWallet,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'categoryId': categoryId,
        'note': note,
        'date': date.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'pinned': pinned,
        'wallet': wallet,
        'isIncome': isIncome,
        'isTransfer': isTransfer,
        'counterWallet': counterWallet,
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j['id'] as String,
        amount: (j['amount'] as num).toDouble(),
        categoryId: _migrateCategoryId(j['categoryId'] as String? ?? 'other'),
        note: j['note'] as String? ?? '',
        date: DateTime.parse(j['date'] as String),
        createdAt: DateTime.parse(j['createdAt'] as String),
        pinned: j['pinned'] as bool? ?? false,
        wallet: j['wallet'] as String? ?? 'Cash',
        isIncome: j['isIncome'] as bool? ?? false,
        isTransfer: j['isTransfer'] as bool? ?? false,
        counterWallet: j['counterWallet'] as String?,
      );

  static String encodeList(List<Expense> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());

  static List<Expense> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Expense.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

/// v1 category ids were Bangla — map them onto the English v2 ids so
/// old data survives the upgrade.
String _migrateCategoryId(String id) {
  switch (id) {
    case 'bazar':
      return 'groceries';
    case 'basha':
      return 'home';
    case 'porashona':
      return 'study';
    case 'oshudh':
      return 'health';
    case 'game':
      return 'gaming';
    case 'addabaji':
      return 'hangout';
    case 'onno':
      return 'other';
    default:
      return id;
  }
}

enum DebtDirection { owedToMe, iOwe }

class Debt {
  final String id;
  final String person;
  final double amount;
  final DebtDirection direction;
  final String note;
  final DateTime date;
  final DateTime createdAt;
  final bool settled;
  final DateTime? settledAt;

  const Debt({
    required this.id,
    required this.person,
    required this.amount,
    required this.direction,
    required this.note,
    required this.date,
    required this.createdAt,
    this.settled = false,
    this.settledAt,
  });

  Debt copyWith({
    String? person,
    double? amount,
    DebtDirection? direction,
    String? note,
    DateTime? date,
    bool? settled,
    DateTime? settledAt,
    bool clearSettledAt = false,
  }) =>
      Debt(
        id: id,
        person: person ?? this.person,
        amount: amount ?? this.amount,
        direction: direction ?? this.direction,
        note: note ?? this.note,
        date: date ?? this.date,
        createdAt: createdAt,
        settled: settled ?? this.settled,
        settledAt: clearSettledAt ? null : (settledAt ?? this.settledAt),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'person': person,
        'amount': amount,
        'direction': direction.name,
        'note': note,
        'date': date.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'settled': settled,
        'settledAt': settledAt?.toIso8601String(),
      };

  factory Debt.fromJson(Map<String, dynamic> j) => Debt(
        id: j['id'] as String,
        person: j['person'] as String? ?? 'Someone',
        amount: (j['amount'] as num).toDouble(),
        direction: (j['direction'] as String?) == 'iOwe'
            ? DebtDirection.iOwe
            : DebtDirection.owedToMe,
        note: j['note'] as String? ?? '',
        date: DateTime.parse(j['date'] as String),
        createdAt: DateTime.parse(j['createdAt'] as String),
        settled: j['settled'] as bool? ?? false,
        settledAt: j['settledAt'] == null
            ? null
            : DateTime.parse(j['settledAt'] as String),
      );

  static String encodeList(List<Debt> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());

  static List<Debt> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Debt.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

/// 1200 -> ৳1,200
String taka(double amount) {
  final whole = amount.round();
  final s = whole.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) {
      buf.write(',');
    }
    buf.write(s[i]);
  }
  return L10n.digits('${whole < 0 ? '-' : ''}৳$buf');
}

String dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today'.tr;
  if (diff == 1) return 'Yesterday'.tr;
  if (diff == -1) return 'Tomorrow'.tr;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final year = d.year == now.year ? '' : ' ${d.year}';
  return L10n.digits('${d.day} ${months[d.month - 1].tr}$year');
}
