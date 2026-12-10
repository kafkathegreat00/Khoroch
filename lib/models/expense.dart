// ignore_for_file: type=lint, deprecated_member_use
import 'dart:convert';

import 'package:flutter/material.dart';

/// A category has its own ink colour — colour is how you recognise
/// it, not decoration. Built-ins ship with the app; the AI and the
/// user can add more (e.g. "Cigarettes") and they persist.
class CategoryDef {
  final String id;
  final String label;
  final String iconName;
  final int inkValue;
  final bool builtin;

  const CategoryDef({
    required this.id,
    required this.label,
    required this.iconName,
    required this.inkValue,
    this.builtin = false,
  });

  Color get ink => Color(inkValue);
  IconData get icon => iconForName(iconName);

  CategoryDef copyWith({String? label, String? iconName, int? inkValue}) =>
      CategoryDef(
        id: id,
        label: label ?? this.label,
        iconName: iconName ?? this.iconName,
        inkValue: inkValue ?? this.inkValue,
        builtin: builtin,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'iconName': iconName,
        'inkValue': inkValue,
        'builtin': builtin,
      };

  factory CategoryDef.fromJson(Map<String, dynamic> j) => CategoryDef(
        id: j['id'] as String,
        label: j['label'] as String? ?? 'Other',
        iconName: j['iconName'] as String? ?? 'receipt',
        inkValue: (j['inkValue'] as num?)?.toInt() ?? 0xFF5C564C,
        builtin: j['builtin'] as bool? ?? false,
      );
}

IconData iconForName(String name) {
  switch (name) {
    case 'transport':
      return Icons.electric_rickshaw_outlined;
    case 'food':
      return Icons.restaurant_outlined;
    case 'groceries':
      return Icons.shopping_basket_outlined;
    case 'home':
      return Icons.home_outlined;
    case 'mobile':
      return Icons.phone_iphone_outlined;
    case 'study':
      return Icons.menu_book_outlined;
    case 'health':
      return Icons.medical_services_outlined;
    case 'gaming':
      return Icons.sports_esports_outlined;
    case 'hangout':
      return Icons.coffee_outlined;
    case 'smoking':
      return Icons.smoking_rooms_outlined;
    case 'shopping':
      return Icons.shopping_bag_outlined;
    case 'gift':
      return Icons.card_giftcard_outlined;
    case 'travel':
      return Icons.flight_outlined;
    case 'bills':
      return Icons.receipt_long_outlined;
    case 'clothes':
      return Icons.checkroom_outlined;
    case 'fitness':
      return Icons.fitness_center_outlined;
    case 'pet':
      return Icons.pets_outlined;
    case 'work':
      return Icons.work_outline_rounded;
    case 'heart':
      return Icons.favorite_border_rounded;
    default:
      return Icons.receipt_long_outlined;
  }
}

const builtinCategories = <CategoryDef>[
  CategoryDef(
      id: 'transport',
      label: 'Transport',
      iconName: 'transport',
      inkValue: 0xFFB45A1B,
      builtin: true),
  CategoryDef(
      id: 'food',
      label: 'Food',
      iconName: 'food',
      inkValue: 0xFF1E5B3F,
      builtin: true),
  CategoryDef(
      id: 'groceries',
      label: 'Groceries',
      iconName: 'groceries',
      inkValue: 0xFF7A5C14,
      builtin: true),
  CategoryDef(
      id: 'home',
      label: 'Home',
      iconName: 'home',
      inkValue: 0xFF44546E,
      builtin: true),
  CategoryDef(
      id: 'mobile',
      label: 'Mobile',
      iconName: 'mobile',
      inkValue: 0xFF5B4A8A,
      builtin: true),
  CategoryDef(
      id: 'study',
      label: 'Study',
      iconName: 'study',
      inkValue: 0xFF8A3B4F,
      builtin: true),
  CategoryDef(
      id: 'health',
      label: 'Health',
      iconName: 'health',
      inkValue: 0xFF1F6E6E,
      builtin: true),
  CategoryDef(
      id: 'gaming',
      label: 'Gaming',
      iconName: 'gaming',
      inkValue: 0xFF3E6B1F,
      builtin: true),
  CategoryDef(
      id: 'hangout',
      label: 'Hangout',
      iconName: 'hangout',
      inkValue: 0xFF8A5A2B,
      builtin: true),
  CategoryDef(
      id: 'other',
      label: 'Other',
      iconName: 'receipt',
      inkValue: 0xFF5C564C,
      builtin: true),
];

/// Ink palette handed out to AI/user-created categories.
const categoryInkPalette = <int>[
  0xFF9C4221, 0xFF276749, 0xFF6B46C1, 0xFF2C5282, 0xFF97266D,
  0xFF285E61, 0xFF975A16, 0xFF553C9A, 0xFF702459, 0xFF234E52,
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

  const Expense({
    required this.id,
    required this.amount,
    required this.categoryId,
    required this.note,
    required this.date,
    required this.createdAt,
    this.pinned = false,
  });

  Expense copyWith({
    double? amount,
    String? categoryId,
    String? note,
    DateTime? date,
    bool? pinned,
  }) =>
      Expense(
        id: id,
        amount: amount ?? this.amount,
        categoryId: categoryId ?? this.categoryId,
        note: note ?? this.note,
        date: date ?? this.date,
        createdAt: createdAt,
        pinned: pinned ?? this.pinned,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'categoryId': categoryId,
        'note': note,
        'date': date.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'pinned': pinned,
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j['id'] as String,
        amount: (j['amount'] as num).toDouble(),
        categoryId: _migrateCategoryId(j['categoryId'] as String? ?? 'other'),
        note: j['note'] as String? ?? '',
        date: DateTime.parse(j['date'] as String),
        createdAt: DateTime.parse(j['createdAt'] as String),
        pinned: j['pinned'] as bool? ?? false,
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
  return '${whole < 0 ? '-' : ''}৳$buf';
}

String dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff == -1) return 'Tomorrow';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final year = d.year == now.year ? '' : ' ${d.year}';
  return '${d.day} ${months[d.month - 1]}$year';
}
